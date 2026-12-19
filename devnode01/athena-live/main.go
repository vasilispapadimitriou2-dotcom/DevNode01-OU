package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
	"time"
)

const (
	listenAddress       = "127.0.0.1:3000"
	localAIAddress      = "http://127.0.0.1:8081"
	localChatEndpoint   = localAIAddress + "/v1/chat/completions"
	localHealthEndpoint = localAIAddress + "/health"
	modelName           = "Llama-3.2-1B-Instruct-Q4_K_M"
	maxRequestBytes     = 64 * 1024
	maxResponseBytes    = 2 * 1024 * 1024
)

var localClient = &http.Client{Timeout: 180 * time.Second}

type chatRequest struct {
	Prompt              string `json:"prompt"`
	ShareSystemSnapshot bool   `json:"share_system_snapshot"`
}

type memoryInfo struct {
	TotalMB     int64 `json:"total_mb"`
	AvailableMB int64 `json:"available_mb"`
}

type networkInfo struct {
	Name  string `json:"name"`
	State string `json:"state"`
}

type blockInfo struct {
	Name      string `json:"name"`
	Model     string `json:"model"`
	SizeBytes int64  `json:"size_bytes"`
	Removable bool   `json:"removable"`
}

type systemSnapshot struct {
	Hostname string        `json:"hostname"`
	Kernel   string        `json:"kernel"`
	Arch     string        `json:"architecture"`
	CPU      string        `json:"cpu"`
	Memory   memoryInfo    `json:"memory"`
	Network  []networkInfo `json:"network"`
	Storage  []blockInfo   `json:"storage"`
	ReadOnly bool          `json:"read_only"`
}

type completionEnvelope struct {
	Choices []struct {
		Message struct {
			Content string `json:"content"`
		} `json:"message"`
	} `json:"choices"`
}

func main() {
	if len(os.Args) > 1 && (os.Args[1] == "--version" || os.Args[1] == "version") {
		fmt.Println("Athena Local Bridge 0.1.0-alpha.3")
		return
	}

	mux := http.NewServeMux()
	uiFiles := http.FileServer(http.Dir("/usr/share/devnode01/ui"))
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if !localHostAllowed(r) {
			http.Error(w, "Forbidden", http.StatusForbidden)
			return
		}
		if r.URL.Path == "/" {
			http.Redirect(w, r, "/athena-shell.html", http.StatusTemporaryRedirect)
			return
		}
		uiFiles.ServeHTTP(w, r)
	})
	mux.HandleFunc("/api/health", healthHandler)
	mux.HandleFunc("/api/system", systemHandler)
	mux.HandleFunc("/api/chat", chatHandler)

	server := &http.Server{
		Addr:              listenAddress,
		Handler:           securityHeaders(mux),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      210 * time.Second,
		IdleTimeout:       30 * time.Second,
	}
	log.Printf("Athena Local Bridge listening on http://localhost:3000 (loopback only)")
	log.Fatal(server.ListenAndServe())
}

func securityHeaders(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Referrer-Policy", "no-referrer")
		w.Header().Set("X-Frame-Options", "DENY")
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("Content-Security-Policy", "default-src 'self'; script-src 'self'; style-src 'self'; connect-src 'self'; img-src 'self' data:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'")
		next.ServeHTTP(w, r)
	})
}

func localHostAllowed(r *http.Request) bool {
	return r.Host == "localhost:3000" || r.Host == "127.0.0.1:3000"
}

func localOriginAllowed(r *http.Request) bool {
	origin := r.Header.Get("Origin")
	return origin == "http://localhost:3000" || origin == "http://127.0.0.1:3000"
}

func modelReady() bool {
	client := &http.Client{Timeout: 1200 * time.Millisecond}
	resp, err := client.Get(localHealthEndpoint)
	if err != nil {
		return false
	}
	defer resp.Body.Close()
	return resp.StatusCode >= 200 && resp.StatusCode < 300
}

func healthHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet || !localHostAllowed(r) {
		http.Error(w, "Not found", http.StatusNotFound)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"service":        "athena-local",
		"mode":           "offline",
		"model":          modelName,
		"available":      modelReady(),
		"runtime":        "llama.cpp",
		"endpoint":       "127.0.0.1:8081",
		"network_needed": false,
		"voice":          "not included in this release; offline text mode only",
		"local_tools":    "read-only system snapshot; no shell execution",
	})
}

func chatHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		http.Error(w, "Method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if !localHostAllowed(r) || !localOriginAllowed(r) {
		http.Error(w, "Unexpected local origin", http.StatusForbidden)
		return
	}
	r.Body = http.MaxBytesReader(w, r.Body, maxRequestBytes)
	defer r.Body.Close()
	var input chatRequest
	if err := json.NewDecoder(r.Body).Decode(&input); err != nil || strings.TrimSpace(input.Prompt) == "" {
		http.Error(w, "A text prompt is required", http.StatusBadRequest)
		return
	}
	input.Prompt = strings.TrimSpace(input.Prompt)
	if len(input.Prompt) > 16*1024 {
		http.Error(w, "Prompt is too large", http.StatusRequestEntityTooLarge)
		return
	}
	if !modelReady() {
		http.Error(w, "The local Llama model is still loading or unavailable. Check /tmp/llama-server.log.", http.StatusServiceUnavailable)
		return
	}

	payload, err := json.Marshal(buildLocalPayload(input.Prompt, input.ShareSystemSnapshot))
	if err != nil {
		http.Error(w, "Could not encode local Athena request", http.StatusInternalServerError)
		return
	}
	req, err := http.NewRequestWithContext(r.Context(), http.MethodPost, localChatEndpoint, bytes.NewReader(payload))
	if err != nil {
		http.Error(w, "Could not create local Athena request", http.StatusInternalServerError)
		return
	}
	req.Header.Set("Content-Type", "application/json")
	req.Header.Set("Accept", "application/json")
	resp, err := localClient.Do(req)
	if err != nil {
		log.Printf("Local Llama request failed: %v", err)
		http.Error(w, "The local Llama runtime did not respond", http.StatusBadGateway)
		return
	}
	defer resp.Body.Close()
	data, err := io.ReadAll(io.LimitReader(resp.Body, maxResponseBytes+1))
	if err != nil || len(data) > maxResponseBytes {
		http.Error(w, "Invalid response from local Llama runtime", http.StatusBadGateway)
		return
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		log.Printf("Local Llama runtime returned HTTP %d", resp.StatusCode)
		http.Error(w, "Local model inference failed", http.StatusBadGateway)
		return
	}
	var result completionEnvelope
	if err := json.Unmarshal(data, &result); err != nil {
		http.Error(w, "Could not decode local model response", http.StatusBadGateway)
		return
	}
	answer := extractLocalOutput(result)
	if answer == "" {
		http.Error(w, "Local model returned no text", http.StatusBadGateway)
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"text": answer, "model": modelName, "mode": "offline"})
}

func buildLocalPayload(prompt string, shareSystemSnapshot bool) map[string]any {
	messages := []any{
		map[string]any{
			"role":    "system",
			"content": "You are Athena, the local offline assistant integrated into DevNode01 PC Live OS. Reply in the user's language; use Greek when the user writes in Greek. Be accurate, practical and transparent about uncertainty. You are a text-only local model. You cannot execute commands, change files, access arbitrary local files or administer the computer. Give instructions for the user to carry out. Keep responses concise unless detail is requested.",
		},
	}
	if shareSystemSnapshot {
		messages = append(messages, map[string]any{
			"role":    "developer",
			"content": systemSnapshotContext(collectSystemSnapshot()),
		})
	}
	messages = append(messages, map[string]any{"role": "user", "content": prompt})
	return map[string]any{
		"model":       modelName,
		"messages":    messages,
		"temperature": 0.35,
		"max_tokens":  384,
		"stream":      false,
	}
}

func systemSnapshotContext(snapshot systemSnapshot) string {
	// Deliberately omit hostname, IP addresses, MAC addresses, serial numbers and credentials.
	shared := struct {
		Kernel       string        `json:"kernel"`
		Architecture string        `json:"architecture"`
		CPU          string        `json:"cpu"`
		Memory       memoryInfo    `json:"memory"`
		Network      []networkInfo `json:"network"`
		Storage      []blockInfo   `json:"storage"`
		ReadOnly     bool          `json:"read_only"`
	}{
		Kernel: snapshot.Kernel, Architecture: snapshot.Arch, CPU: snapshot.CPU,
		Memory: snapshot.Memory, Network: snapshot.Network, Storage: snapshot.Storage, ReadOnly: true,
	}
	data, err := json.Marshal(shared)
	if err != nil {
		return "A local read-only system snapshot was requested but could not be encoded."
	}
	return "The user explicitly chose to attach this read-only local DevNode01 system snapshot for this prompt. It contains no hostname, IP address, MAC address, serial number or credentials. It grants no permission to change the system. Snapshot JSON: " + string(data)
}

func extractLocalOutput(result completionEnvelope) string {
	if len(result.Choices) == 0 {
		return ""
	}
	return strings.TrimSpace(result.Choices[0].Message.Content)
}

func systemHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet || !localHostAllowed(r) {
		http.Error(w, "Not found", http.StatusNotFound)
		return
	}
	writeJSON(w, http.StatusOK, collectSystemSnapshot())
}

func collectSystemSnapshot() systemSnapshot {
	hostname, _ := os.Hostname()
	kernel, _ := os.ReadFile("/proc/sys/kernel/osrelease")
	cpuInfo, _ := os.ReadFile("/proc/cpuinfo")
	memInfo, _ := os.ReadFile("/proc/meminfo")
	return systemSnapshot{
		Hostname: hostname, Kernel: strings.TrimSpace(string(kernel)), Arch: runtime.GOARCH,
		CPU: parseCPU(string(cpuInfo)), Memory: parseMemory(string(memInfo)),
		Network: readNetworkInterfaces(), Storage: readBlockDevices(), ReadOnly: true,
	}
}

func parseCPU(raw string) string {
	for _, line := range strings.Split(raw, string([]byte{10})) {
		if strings.HasPrefix(line, "model name") || strings.HasPrefix(line, "Hardware") || strings.HasPrefix(line, "Processor") {
			if _, value, ok := strings.Cut(line, ":"); ok {
				return strings.TrimSpace(value)
			}
		}
	}
	return "Not reported"
}

func parseMemory(raw string) memoryInfo {
	values := map[string]int64{}
	for _, line := range strings.Split(raw, string([]byte{10})) {
		fields := strings.Fields(line)
		if len(fields) >= 2 {
			value, err := strconv.ParseInt(fields[1], 10, 64)
			if err == nil {
				values[strings.TrimSuffix(fields[0], ":")] = value
			}
		}
	}
	available := values["MemAvailable"]
	if available == 0 {
		available = values["MemFree"]
	}
	return memoryInfo{TotalMB: values["MemTotal"] / 1024, AvailableMB: available / 1024}
}

func readNetworkInterfaces() []networkInfo {
	entries, err := os.ReadDir("/sys/class/net")
	if err != nil {
		return []networkInfo{}
	}
	out := make([]networkInfo, 0, len(entries))
	for _, entry := range entries {
		state, _ := os.ReadFile(filepath.Join("/sys/class/net", entry.Name(), "operstate"))
		out = append(out, networkInfo{Name: entry.Name(), State: strings.TrimSpace(string(state))})
	}
	return out
}

func readBlockDevices() []blockInfo {
	entries, err := os.ReadDir("/sys/class/block")
	if err != nil {
		return []blockInfo{}
	}
	out := make([]blockInfo, 0, len(entries))
	for _, entry := range entries {
		name := entry.Name()
		if strings.HasPrefix(name, "loop") || strings.HasPrefix(name, "ram") || strings.HasPrefix(name, "zram") {
			continue
		}
		base := filepath.Join("/sys/class/block", name)
		sizeRaw, _ := os.ReadFile(filepath.Join(base, "size"))
		sectors, _ := strconv.ParseInt(strings.TrimSpace(string(sizeRaw)), 10, 64)
		modelRaw, _ := os.ReadFile(filepath.Join(base, "device", "model"))
		removableRaw, _ := os.ReadFile(filepath.Join(base, "removable"))
		out = append(out, blockInfo{
			Name: name, Model: strings.TrimSpace(string(modelRaw)), SizeBytes: sectors * 512,
			Removable: strings.TrimSpace(string(removableRaw)) == "1",
		})
	}
	return out
}

func writeJSON(w http.ResponseWriter, status int, value any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(value)
}
