// Package main prints a greeting.
package main

import "fmt"

func main() {
	fmt.Println(greeting("world"))
}

func greeting(name string) string {
	return "Hello, " + name + "!"
}

func describe(count int) string {
	return fmt.Sprintf("%s items", count)
}
