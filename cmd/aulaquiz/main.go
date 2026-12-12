package main

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/url"
	"os"
	"os/signal"
	"strconv"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/coder/websocket"
	"github.com/dperalta86/aulaQuiz/web"
)

type config struct {
	port         int
	quizPath     string
	teacherToken string
	origin       string
}

func loadConfig() (config, error) {
	cfg := config{
		port:         8080,
		quizPath:     os.Getenv("QUIZ_PATH"),
		teacherToken: os.Getenv("TEACHER_TOKEN"),
		origin:       os.Getenv("ALLOWED_ORIGIN"),
	}
	if raw := os.Getenv("PORT"); raw != "" {
		port, err := strconv.ParseUint(raw, 10, 16)
		if err != nil || port == 0 {
			return config{}, errors.New("PORT debe estar entre 1 y 65535")
		}
		cfg.port = int(port)
	}
	if strings.TrimSpace(cfg.teacherToken) == "" {
		return config{}, errors.New("falta TEACHER_TOKEN")
	}
	if cfg.origin != "" {
		u, err := url.Parse(cfg.origin)
		if err != nil || (u.Scheme != "http" && u.Scheme != "https") || u.Hostname() == "" || cfg.origin != u.Scheme+"://"+u.Host {
			return config{}, errors.New("ALLOWED_ORIGIN debe ser un origen HTTP o HTTPS sin ruta")
		}
	}
	if cfg.quizPath == "" {
		return config{}, errors.New("falta QUIZ_PATH")
	}
	data, err := os.ReadFile(cfg.quizPath)
	if err != nil || !json.Valid(data) {
		return config{}, errors.New("QUIZ_PATH debe indicar un archivo JSON legible")
	}
	return cfg, nil
}

func main() {
	logger := log.New(os.Stdout, "", 0)
	cfg, err := loadConfig()
	if err != nil {
		logger.Fatal(err)
	}
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	ln, err := net.Listen("tcp", fmt.Sprintf(":%d", cfg.port))
	if err != nil {
		logger.Fatal("no se pudo escuchar en PORT")
	}
	logger.Printf("aulaQuiz en puerto %d", cfg.port)
	if err := serve(ctx, ln, cfg.origin); err != nil {
		logger.Fatal("el servidor terminó con error")
	}
	logger.Print("servidor detenido")
}

func serve(ctx context.Context, ln net.Listener, origin string) error {
	var sockets sync.WaitGroup
	mux := http.NewServeMux()
	mux.Handle("GET /", http.FileServerFS(web.Files()))
	mux.HandleFunc("GET /healthz", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "text/plain; charset=utf-8")
		fmt.Fprintln(w, "ok")
	})
	mux.HandleFunc("GET /ws", func(w http.ResponseWriter, r *http.Request) {
		if origin != "" && r.Header.Get("Origin") != origin {
			http.Error(w, "origen no permitido", http.StatusForbidden)
			return
		}
		// Registrar antes del upgrade. Shutdown deja de seguir las conexiones
		// HTTP apenas pasan a manos del manejador WebSocket.
		sockets.Add(1)
		defer sockets.Done()
		conn, err := websocket.Accept(w, r, nil)
		if err != nil {
			return
		}
		defer conn.CloseNow()
		conn.SetReadLimit(4096)
		// Mantener activa la lectura para procesar el cierre del par.
		closed := make(chan struct{})
		stopClose := context.AfterFunc(ctx, func() {
			defer close(closed)
			conn.Close(websocket.StatusGoingAway, "apagado del servidor")
		})
		_, _, err = conn.Read(r.Context())
		if !stopClose() {
			<-closed
		} else if err == nil {
			conn.Close(websocket.StatusPolicyViolation, "mensajes de juego no disponibles")
		}
	})

	server := &http.Server{
		Handler:           mux,
		ReadHeaderTimeout: 5 * time.Second,
		IdleTimeout:       60 * time.Second,
		// net/http puede incluir IP y detalles de la petición en sus errores.
		ErrorLog: log.New(io.Discard, "", 0),
	}
	result := make(chan error, 1)
	go func() { result <- server.Serve(ln) }()
	select {
	case err := <-result:
		return fmt.Errorf("servir HTTP: %w", err)
	case <-ctx.Done():
	}
	deadline, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := server.Shutdown(deadline); err != nil {
		server.Close()
		return fmt.Errorf("cerrar HTTP: %w", err)
	}
	if err := <-result; !errors.Is(err, http.ErrServerClosed) {
		return fmt.Errorf("detener servidor: %w", err)
	}
	done := make(chan struct{})
	go func() {
		sockets.Wait()
		close(done)
	}()
	select {
	case <-done:
		return nil
	case <-deadline.Done():
		return deadline.Err()
	}
}
