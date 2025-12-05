package main

import (
	"fmt"
	"log"
	"net/http"
	"os"
)

func main() {
	// 获取端口号，默认为 8080
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// 主处理器
	http.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		hostname, _ := os.Hostname()
		response := fmt.Sprintf("🎉 Hello World from Knative!\n\n")
		response += fmt.Sprintf("主机名: %s\n", hostname)
		response += fmt.Sprintf("请求路径: %s\n", r.URL.Path)
		response += fmt.Sprintf("请求方法: %s\n", r.Method)
		
		w.Header().Set("Content-Type", "text/plain; charset=utf-8")
		fmt.Fprint(w, response)
		
		log.Printf("收到请求: %s %s 来自 %s", r.Method, r.URL.Path, r.RemoteAddr)
	})

	// 健康检查端点
	http.HandleFunc("/health", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		fmt.Fprint(w, "OK")
	})

	// 就绪检查端点
	http.HandleFunc("/ready", func(w http.ResponseWriter, r *http.Request) {
		w.WriteHeader(http.StatusOK)
		fmt.Fprint(w, "READY")
	})

	// 启动服务器
	addr := ":" + port
	log.Printf("🚀 服务器启动在端口 %s", port)
	if err := http.ListenAndServe(addr, nil); err != nil {
		log.Fatalf("服务器启动失败: %v", err)
	}
}
