http-server-folder := http-server

build-http-server: ${http-server-folder}/main.go
	go build -o zk-prover-server ${http-server-folder}/main.go

run-http-server:
	go run ${http-server-folder}/main.go