package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net/http"
	"os"
	"sync/atomic"
)

// The `json:"whatever"` bit is a way to tell the JSON
// encoder and decoder to use those names instead of the
// capitalised names
type ZKProof struct {
	Proof []byte `json:"proof"`
}

type Message struct {
	Message string `json:"message"`
}

var proof *ZKProof = &ZKProof{
	Proof: []byte{0, 1},
}

var busyMessgage Message = Message{
	Message: "prover is busy - try later",
}

var goodToGo Message = Message{
	Message: "prover is ready",
}

var proofInProgress *atomic.Bool = &atomic.Bool{}

func tomHandler(w http.ResponseWriter, r *http.Request) {
	switch r.Method {
	case "GET":
		// Just send out the JSON version of 'tom'
		if proofInProgress.Load() {
			j, _ := json.Marshal(busyMessgage)
			w.Write(j)
		} else {
			j, _ := json.Marshal(goodToGo)
			w.Write(j)

		}
	case "POST":

		if proofInProgress.Load() {
			j, _ := json.Marshal(proof)
			w.Write(j)
		} else {
			proofInProgress.Store(true)
			j, _ := json.Marshal(proof)
			w.Write(j)
		}

	default:
		w.WriteHeader(http.StatusMethodNotAllowed)
		fmt.Fprintf(w, "I can't do that.")
	}
}

func calculateProof() bool {
	proofInProgress.Store(true)
	return true
}

func main() {
	http.HandleFunc("/zk_proof", tomHandler)
	log.Println("Go!")
	err := http.ListenAndServe(":8888", nil)
	if errors.Is(err, http.ErrServerClosed) {
		fmt.Printf("server closed\n")
	} else if err != nil {
		fmt.Printf("error starting server: %s\n", err)
		os.Exit(1)
	}
}
