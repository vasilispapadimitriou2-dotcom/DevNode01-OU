package main

import (
	"encoding/json"
	"strings"
	"testing"
)

func TestBuildLocalPayloadDefaultsToOfflineNoSystemSnapshot(t *testing.T) {
	payload := buildLocalPayload("hello", false)
	if payload["model"] != modelName {
		t.Fatalf("unexpected model: %v", payload["model"])
	}
	if payload["stream"] != false {
		t.Fatal("streaming should be disabled for the simple local bridge")
	}
	messages := payload["messages"].([]any)
	if len(messages) != 2 {
		t.Fatalf("expected system and user messages, got %d", len(messages))
	}
	raw, _ := json.Marshal(payload)
	if strings.Contains(string(raw), "Snapshot JSON:") {
		t.Fatal("system snapshot must not be added by default")
	}
}

func TestBuildLocalPayloadAddsSnapshotOnlyAfterOptIn(t *testing.T) {
	without, _ := json.Marshal(buildLocalPayload("hello", false))
	if strings.Contains(string(without), "Snapshot JSON:") {
		t.Fatal("local system snapshot must be off by default")
	}
	with, _ := json.Marshal(buildLocalPayload("hello", true))
	if !strings.Contains(string(with), "Snapshot JSON:") {
		t.Fatal("explicit opt-in must attach the local system snapshot")
	}
}

func TestExtractLocalOutput(t *testing.T) {
	var result completionEnvelope
	const body = `{"choices":[{"message":{"content":"Athena is running locally."}}]}`
	if err := json.Unmarshal([]byte(body), &result); err != nil {
		t.Fatal(err)
	}
	if got := extractLocalOutput(result); got != "Athena is running locally." {
		t.Fatalf("got %q", got)
	}
}

func TestSystemSnapshotContextOmitsIdentifiers(t *testing.T) {
	snapshot := systemSnapshot{
		Hostname: "private-host-name", Kernel: "6.18-test", Arch: "amd64",
		CPU: "Example CPU", Memory: memoryInfo{TotalMB: 4096, AvailableMB: 2048},
		Network: []networkInfo{{Name: "eth0", State: "up"}},
		Storage: []blockInfo{{Name: "sda", Model: "Test Disk", SizeBytes: 120000000000}},
		ReadOnly: true,
	}
	context := systemSnapshotContext(snapshot)
	if !strings.Contains(context, "Example CPU") || !strings.Contains(context, "eth0") {
		t.Fatal("expected read-only system details in snapshot context")
	}
	if strings.Contains(context, "private-host-name") {
		t.Fatal("hostname must not be sent to Athena")
	}
}

func TestSystemSnapshotIsReadOnly(t *testing.T) {
	snapshot := collectSystemSnapshot()
	if !snapshot.ReadOnly {
		t.Fatal("system snapshot must always be marked read-only")
	}
	if snapshot.Arch == "" {
		t.Fatal("architecture should be present")
	}
}
