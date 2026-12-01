package main

import pq "core:container/priority_queue"
import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:time"

Error :: union {
    os.Error,
    Parse_Error,
}

Parse_Error :: struct {}

main :: proc() {
    run_test(challenge0, "day1/dummy0.txt", 186276)
    run_test(challenge0, "day1/input0.txt", 369234600)
    run_test(challenge1, "day1/dummy0.txt", 193050)
    run_test(challenge1, "day1/input0.txt", 449414595)
}

run_test :: proc(
    fn: proc(data: []int) -> (ans: int, err: Error),
    data_path: string,
    expected: int,
) {
    // Read file to string
    content, io_err := os.read_entire_file(data_path, context.allocator)
    if io_err != nil {
        fmt.printfln("Failed to read input file '%v'", data_path)
        return
    }
    defer delete(content, context.allocator)
    content_str := string(content)

    // Extract data
    data: [dynamic]int
    defer delete(data)
    for line in strings.split_lines_iterator(&content_str) {
        n, ok := strconv.parse_int(strings.trim_space(line))
        if !ok {
            fmt.printfln("Failed to parse number")
            return
        }
        append(&data, n)
    }

    // Run
    start := time.tick_now()
    ans, err := fn(data[:])
    elapsed := time.tick_since(start)

    // Report result
    if err != nil {
        fmt.printfln("Error (%v, took: %v)", err, elapsed)
    } else if ans == expected {
        fmt.printfln("Correct answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    } else {
        fmt.printfln("Incorrect answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    }
}

challenge0 :: proc(data: []int) -> (ans: int, err: Error) {
    return top3(data, asc)
}

challenge1 :: proc(data: []int) -> (ans: int, err: Error) {
    return top3(data, desc)
}

top3 :: proc(data: []int, $sort_fn: proc(lhs, rhs: int) -> bool) -> (ans: int, err: Error) {
    ans = 1
    err = nil

    // Count occurrences (O(n))
    count_map: map[int]int
    defer delete(count_map)
    for n in data {
        count_map[n] += 1
    }

    // Find top3 occurrences via insertion into a priority queue (worst case O(n*log(n)), average O(n))
    Entry :: struct {
        n:     int,
        count: int,
    }

    top3: pq.Priority_Queue(Entry)
    pq.init(
        &top3,
        proc(lhs, rhs: Entry) -> bool {return sort_fn(lhs.count, rhs.count)},
        pq.default_swap_proc(Entry),
    )
    defer pq.destroy(&top3)

    for n, count in count_map {
        pq.push(&top3, Entry{n, count})
        if pq.len(top3) > 3 {
            pq.pop(&top3)
        }
    }

    // Multiply the entries in the queue to find the answer (O(1))
    for entry in top3.queue {
        ans *= entry.n
    }

    return
}

desc :: proc(lhs, rhs: int) -> bool {return lhs > rhs}

asc :: proc(lhs, rhs: int) -> bool {return lhs < rhs}
