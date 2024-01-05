package main

import (
	"os"

	"github.com/composablefi/zk-ed25519/signature_verifier"
)

func main() {
	R, S, A, M := signature_verifier.RandomInput(16)
	output, _ := os.Create("batchinput_test.json")
	defer output.Close()
	signature_verifier.InputToJSONCircom(output, R, S, A, M)
}
