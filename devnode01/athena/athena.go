// Athena is a local-only DevNode01 assistant client. It talks to the
// llama.cpp server on loopback and never requires credentials or Internet.
package main

import (
	"bufio"
	"bytes"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"strings"
	"time"
)

var version = "dev"

const (
	localEndpoint  = "http://127.0.0.1:8081/v1/chat/completions"
	healthEndpoint = "http://127.0.0.1:8081/health"
	modelName      = "Llama-3.2-1B-Instruct-Q4_K_M"
)

type chatEnvelope struct {
	Choices []struct {
		Message struct {
			Content string `json:"content"`
		} `json:"message"`
	} `json:"choices"`
}

func main() {
	if len(os.Args) > 1 {
		switch os.Args[1] {
		case "version", "--version", "-v":
			fmt.Print("Athena ")
			fmt.Print(version)
			fmt.Println(" — local offline assistant")
			return
		case "status":
			status()
			return
		case "help", "--help", "-h":
			usage()
			return
		}
	}
	if len(os.Args) > 1 {
		answer, err := ask(strings.TrimSpace(strings.Join(os.Args[1:], " ")))
		if err != nil {
			fail(err)
		}
		fmt.Println(answer)
		return
	}
	repl()
}

func usage() {
	fmt.Print("Athena ")
	fmt.Print(version)
	fmt.Println(" — DevNode01 offline AI")
	fmt.Println()
	fmt.Println("Usage:")
	fmt.Println("  athena          start a local interactive conversation")
	fmt.Println("  athena QUESTION ask the local model one question")
	fmt.Println("  athena status   check the local model runtime")
	fmt.Println("  /exit           close an interactive conversation")
	fmt.Println("No API key or Internet connection is required.")
	fmt.Println("Athena cannot execute local commands or change the operating system.")
}

func status() {
	client := &http.Client{Timeout: 2 * time.Second}
	resp, err := client.Get(healthEndpoint)
	if err != nil {
		fmt.Println("Athena local model: STARTING or UNAVAILABLE")
		fmt.Println("Check /tmp/llama-server.log.")
		os.Exit(1)
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		fmt.Printf("Athena local model: HTTP %d", resp.StatusCode)
		fmt.Println()
		os.Exit(1)
	}
	fmt.Println("Athena local model: READY")
	fmt.Println("Model:", modelName)
	fmt.Println("Mode: OFFLINE · TEXT ONLY")
}

func repl() {
	fmt.Println("ATHENA — DEVNODE01 OFFLINE ASSISTANT")
	fmt.Print("Model: ")
	fmt.Print(modelName)
	fmt.Println(" · No Internet · No API key")
	fmt.Println("Type /exit to return to the Control Center.")
	scanner := bufio.NewScanner(os.Stdin)
	scanner.Buffer(make([]byte, 4096), 16*1024)
	for {
		fmt.Print("You > ")
		if !scanner.Scan() {
			if err := scanner.Err(); err != nil {
				fmt.Fprintln(os.Stderr, err)
			}
			return
		}
		prompt := strings.TrimSpace(scanner.Text())
		if prompt == "" {
			continue
		}
		if prompt == "/exit" || prompt == "/quit" {
			return
		}
		answer, err := ask(prompt)
		if err != nil {
			fmt.Fprintln(os.Stderr, "Athena error:", err)
			continue
		}
		fmt.Println()
		fmt.Println("Athena > " + answer)
	}
}

func ask(prompt string) (string, error) {
	if prompt == "" {
		return "", errors.New("empty prompt")
	}
	payload := map[string]any{
		"model": modelName,
		"messages": []any{
			map[string]any{
				"role": "system",
				"content": "You are Athena, the local offline assistant integrated into DevNode01 PC Live OS. Reply in the user's language, using Greek when the user writes in Greek. Be accurate and practical. You are text-only and offline. You cannot execute commands, change files, access arbitrary local files or administer this machine. Explain steps for the user to perform.",
			},
			map[string]any{"role": "user", "content": prompt},
		},
		"temperature": 0.35,
		"max_tokens": 384,
		"stream": false,
	}
	body, err := json.Marshal(payload)
	if err != nil {
		return "", fmt.Errorf("encode local request: %w", err)
	}
	req, err := http.NewRequest(http.MethodPost, localEndpoint, bytes.NewReader(body))
	if err != nil {
		return "", fmt.Errorf("create local request: %w", err)
	}
	req.Header.Set("Content-Type", "application/json")
	client := &http.Client{Timeout: 180 * time.Second}
	resp, err := client.Do(req)
	if err != nil {
		return "", fmt.Errorf("local Llama runtime is unavailable: %w", err)
	}
	defer resp.Body.Close()
	data, err := io.ReadAll(io.LimitReader(resp.Body, 2*1024*1024))
	if err != nil {
		return "", fmt.Errorf("read local response: %w", err)
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return "", fmt.Errorf("local model returned HTTP %d", resp.StatusCode)
	}
	var result chatEnvelope
	if err := json.Unmarshal(data, &result); err != nil {
		return "", fmt.Errorf("decode local response: %w", err)
	}
	if len(result.Choices) == 0 {
		return "", errors.New("local model returned no response")
	}
	answer := strings.TrimSpace(result.Choices[0].Message.Content)
	if answer == "" {
		return "", errors.New("local model returned empty text")
	}
	return answer, nil
}

func fail(err error) {
	fmt.Fprintln(os.Stderr, "Athena:", err)
	os.Exit(1)
}
