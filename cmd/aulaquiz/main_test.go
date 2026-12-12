package main

import (
	"context"
	"io"
	"net"
	"net/http"
	"strings"
	"testing"
	"time"

	"github.com/coder/websocket"
)

func TestLoadConfig(t *testing.T) {
	t.Setenv("PORT", "")
	t.Setenv("TEACHER_TOKEN", "ficticio")
	t.Setenv("QUIZ_PATH", "../../testdata/quiz.json")
	t.Setenv("ALLOWED_ORIGIN", "")
	cfg, err := loadConfig()
	if err != nil || cfg.port != 8080 || cfg.teacherToken != "ficticio" {
		t.Fatalf("configuración predeterminada incorrecta: %v", err)
	}
	t.Setenv("PORT", "9001")
	t.Setenv("ALLOWED_ORIGIN", "https://quiz.example.org")
	cfg, err = loadConfig()
	if err != nil || cfg.port != 9001 || cfg.origin != "https://quiz.example.org" {
		t.Fatalf("configuración personalizada incorrecta: %v", err)
	}
	for _, tc := range []struct{ key, value string }{
		{"PORT", "0"}, {"PORT", "65536"}, {"PORT", "abc"},
		{"TEACHER_TOKEN", " "}, {"QUIZ_PATH", ""}, {"QUIZ_PATH", "inexistente"},
		{"QUIZ_PATH", "main.go"}, {"ALLOWED_ORIGIN", "*"}, {"ALLOWED_ORIGIN", "https://quiz.example.org/ruta"},
	} {
		t.Run(tc.key, func(t *testing.T) {
			t.Setenv(tc.key, tc.value)
			_, err := loadConfig()
			if err == nil || !strings.Contains(err.Error(), tc.key) || strings.Contains(err.Error(), "ficticio") {
				t.Fatalf("se esperaba un error de configuración sin secretos: %v", err)
			}
		})
	}
}

func TestServer(t *testing.T) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatal(err)
	}
	addr := ln.Addr().String()
	base := "http://" + addr
	lifetime, stop := context.WithCancel(t.Context())
	defer stop()
	result := make(chan error, 1)
	go func() { result <- serve(lifetime, ln, base) }()
	client := &http.Client{Timeout: 3 * time.Second}
	defer client.CloseIdleConnections()
	for _, tc := range []struct {
		path   string
		status int
		want   string
	}{
		{"/healthz", 200, "ok\n"}, {"/", 200, "aulaQuiz"}, {"/style.css", 200, "system-ui"},
		{"/embed.go", 404, ""}, {"/testdata/quiz.json", 404, ""}, {"/.env", 404, ""},
		{"/ws", 403, ""},
	} {
		t.Run(tc.path, func(t *testing.T) {
			resp, err := client.Get(base + tc.path)
			if err != nil {
				t.Fatal(err)
			}
			defer resp.Body.Close()
			data, err := io.ReadAll(resp.Body)
			if err != nil || resp.StatusCode != tc.status || !strings.Contains(string(data), tc.want) {
				t.Fatalf("HTTP %d, cuerpo %q, error %v", resp.StatusCode, data, err)
			}
		})
	}
	ctx, cancel := context.WithTimeout(t.Context(), 8*time.Second)
	defer cancel()
	dial := func(origin string) (*websocket.Conn, *http.Response, error) {
		return websocket.Dial(ctx, "ws://"+addr+"/ws", &websocket.DialOptions{HTTPHeader: http.Header{"Origin": {origin}}})
	}
	if conn, resp, err := dial("https://otro.example.org"); err == nil || resp == nil || resp.StatusCode != 403 {
		if conn != nil {
			conn.CloseNow()
		}
		t.Fatal("se esperaba HTTP 403 para otro origen")
	}
	t.Run("datos antes de implementar salas", func(t *testing.T) {
		conn, _, err := dial(base)
		if err != nil {
			t.Fatal(err)
		}
		defer conn.CloseNow()
		if err := conn.Write(ctx, websocket.MessageText, []byte("{}")); err != nil {
			t.Fatal(err)
		}
		_, _, err = conn.Read(ctx)
		if websocket.CloseStatus(err) != websocket.StatusPolicyViolation {
			t.Fatalf("se esperaba cierre 1008: %v", err)
		}
	})
	var peers []*websocket.Conn
	for range 3 {
		conn, _, err := dial(base)
		if err != nil {
			t.Fatal(err)
		}
		defer conn.CloseNow()
		peers = append(peers, conn)
	}
	stop()
	for _, conn := range peers {
		_, _, err := conn.Read(ctx)
		if websocket.CloseStatus(err) != websocket.StatusGoingAway {
			t.Fatalf("se esperaba cierre 1001: %v", err)
		}
	}
	select {
	case err := <-result:
		if err != nil {
			t.Fatal(err)
		}
	case <-ctx.Done():
		t.Fatal("el servidor no se detuvo")
	}
}
