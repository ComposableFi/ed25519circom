package main

import (
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/exec"
	"sync"
	"sync/atomic"
)

const (
	NOT_RUNNING         = "not_running"
	IN_PROGRESS         = "in_progress"
	EXECUTION_COMPLETED = "execution_completed"
	EXECUTION_FAILED    = "execution_failed"
)

type ProverInput struct {
	PublicKeys []byte `json:"public_keys"`
	Signatures []byte `json:"signatures"`
	Messages   []byte `json:"messages"`
}

type ZKProof struct {
	Proof string `json:"proof"` // base 64 encoded
}

type Message struct {
	Message string `json:"message"`
	Proof   string `json:"proof"` // base 64 encoded
}

var proof *ZKProof = &ZKProof{
	Proof: base64.StdEncoding.EncodeToString([]byte{1, 2}), // mock base64 encoding proof
}

var proofSubmittedMessage Message = Message{
	Message: "proof submitted",
}

var busyMessgage Message = Message{
	Message: "prover is busy",
}

var goodToGo Message = Message{
	Message: "prover is ready",
}

// SafeCounter is safe to use concurrently.
type CurrentExecutionCode struct {
	mu     sync.Mutex
	Status string
}

var proofInProgress *atomic.Bool = &atomic.Bool{}
var currentExecution *CurrentExecutionCode = &CurrentExecutionCode{
	Status: NOT_RUNNING,
}

func proofHandler(w http.ResponseWriter, r *http.Request) {
	switch r.Method {
	case "GET":
		// Just send out the JSON version of 'tom'
		if proofInProgress.Load() {
			j, _ := json.Marshal(busyMessgage)
			w.Write(j)
		} else {
			var msg Message = Message{
				Message: currentExecution.Status,
			}
			if currentExecution.Status == EXECUTION_COMPLETED {
				msg.Proof = proof.Proof
			}
			j, _ := json.Marshal(msg)
			w.Write(j)

		}
	case "POST":

		if proofInProgress.Load() {
			j, _ := json.Marshal(busyMessgage)
			w.Write(j)

		} else {
			proofInProgress.Store(true)
			j, _ := json.Marshal(proofSubmittedMessage)
			w.Write(j)
			// fake completion
			go calculateProof()

		}

	default:
		w.WriteHeader(http.StatusMethodNotAllowed)
		fmt.Fprintf(w, "I can't do that.")
	}
}

func calculateProof() {
	log.Println("ZK prover: calling prover")
	proofInProgress.Store(true)
	cmd := exec.Command("echo", "hello")
	if err := cmd.Run(); err != nil {
		log.Print("ZK prover: error during execution - ", err)
		currentExecution.mu.Lock()
		currentExecution.Status = EXECUTION_FAILED
		currentExecution.mu.Unlock()
		proofInProgress.Store(false)
		return
	}
	currentExecution.mu.Lock()
	currentExecution.Status = EXECUTION_COMPLETED
	currentExecution.mu.Unlock()
	log.Print("ZK prover: execution succeed")
	proofInProgress.Store(false)

}

func main() {
	http.HandleFunc("/zk_proof", proofHandler)
	err := http.ListenAndServe(":8888", nil)
	if errors.Is(err, http.ErrServerClosed) {
		fmt.Printf("server closed\n")
	} else if err != nil {
		fmt.Printf("error starting server: %s\n", err)
		os.Exit(1)
	}
}
