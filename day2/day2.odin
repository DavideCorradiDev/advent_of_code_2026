package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:time"

main :: proc() {
    run_test(challenge0, "day2/dummy0.txt", 16)
    run_test(challenge0, "day2/dummy1.txt", 11)
    run_test(challenge0, "day2/dummy2.txt", 30)
    run_test(challenge0, "day2/dummy3.txt", 35)
    run_test(challenge0, "day2/input.txt", 3564)

    run_test(challenge1, "day2/dummy4.txt", 32)
    run_test(challenge1, "day2/dummy5.txt", 33)
    run_test(challenge1, "day2/dummy6.txt", 55)
    run_test(challenge1, "day2/dummy7.txt", 103)
    run_test(challenge1, "day2/input.txt", 5713)
}

run_test :: proc(
    fn: proc(data: []rune) -> (ans: int, ok: bool),
    data_path: string,
    expected: int,
) {
    // Read file
    content, io_err := os.read_entire_file(data_path, context.allocator)
    if io_err != nil {
        fmt.printfln("Failed to read input file '%v'", data_path)
        return
    }
    defer delete(content, context.allocator)

    data := slice.mapper(content, proc(x: byte) -> rune {return rune(x)})
    defer delete(data)

    // Run
    start := time.tick_now()
    ans, ok := fn(data[:])
    elapsed := time.tick_since(start)

    // Report result
    if !ok {
        fmt.printfln("Error (took: %v)", elapsed)
    } else if ans == expected {
        fmt.printfln("Correct answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    } else {
        fmt.printfln("Incorrect answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    }
}

challenge0 :: proc(data: []rune) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    pattern, distances := pattern_with_distances()
    defer delete(distances)

    curr := pattern[0]
    for x in data {
        ans += distances[{curr, x}]
        curr = x
    }

    return
}

challenge1 :: proc(data: []rune) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    pattern, distances := pattern_with_distances()
    defer delete(distances)

    counters: map[rune]int
    defer delete(counters)
    for x in data {
        counters[x] += 1
    }

    curr := pattern[0]
    for len(counters) > 0 {
        furthest_color: rune
        furthest_distance := 0
        for next in counters {
            distance := distances[{curr, next}]
            if distance > furthest_distance {
                furthest_distance = distance
                furthest_color = next
            }
        }

        ans += furthest_distance + len(pattern) * (counters[furthest_color] - 1)
        curr = furthest_color
        delete_key(&counters, furthest_color)
    }

    return
}

pattern_with_distances :: proc() -> (pattern: [6]rune, distances: map[Pair]int) {
    pattern = {'r', 'o', 'y', 'g', 'b', 'v'}

    positions: map[rune]int
    defer delete(positions)
    for x, i in pattern {
        positions[x] = i
    }

    for from, from_i in positions {
        for to, to_i in positions {
            distance := to_i - from_i
            if distance <= 0 {
                distance += len(positions)
            }
            distances[{from, to}] = distance
        }
    }

    return
}
Pair :: struct {
    from: rune,
    to:   rune,
}
