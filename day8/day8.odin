package main

import "core:fmt"
import "core:time"
import "core:unicode/utf8"

main :: proc() {
    run_test(challenge0, "abcde", 60, 8, "dceacbed")
    run_test(challenge0, "rdjqmwtp", 1672, 16, "wmdjrpqjtwmqrptw")

    run_test(challenge0_bis, "abcde", 60, 8, "dceacbed")
    run_test(challenge0_bis, "rdjqmwtp", 1672, 16, "wmdjrpqjtwmqrptw")

    run_test(challenge1, "abcde", 60, 8, "edebcaac")
    run_test(challenge1, "rdjqmwtp", 1672, 16, "djrpttjqmdjrpmwm")
}

run_test :: proc(
    fn: proc(seed: string, pw_start: int, pw_lenght: int) -> (ans: string, ok: bool),
    seed: string,
    pw_start: int,
    pw_length: int,
    expected: string,
) {
    // Test input is 1-indexed.
    pw_start := pw_start - 1

    // Run
    time_start := time.tick_now()
    ans, fn_ok := fn(seed, pw_start, pw_length)
    defer delete(ans)
    elapsed := time.tick_since(time_start)

    // Report result
    if !fn_ok {
        fmt.printfln("Error (took: %v)", elapsed)
    } else if ans == expected {
        fmt.printfln("Correct answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    } else {
        fmt.printfln("Incorrect answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    }
}

challenge0 :: proc(seed: string, pw_start: int, pw_length: int) -> (ans: string, ok: bool) {
    l := pw_start + pw_length
    s := make([dynamic]rune, l)
    defer delete(s)

    for c, i in seed {
        s[i] = c
    }

    n := 1
    j := 0
    for i in len(seed) ..< l {
        s[i] = s[2 * (n - 1) - j]
        j += 1
        if j >= n {
            n += 1
            j = 0
        }
    }

    ans = utf8.runes_to_string(s[(l - pw_length):])
    ok = true
    return
}

challenge1 :: proc(seed: string, pw_start: int, pw_length: int) -> (ans: string, ok: bool) {
    return challenge0_bis(seed, pw_start + 100_000_000_000_000, pw_length)
}

challenge0_bis :: proc(seed: string, pw_start: int, pw_length: int) -> (ans: string, ok: bool) {
    l := pw_start + pw_length

    v := build_intervals(seed, l)
    defer delete(v)

    mem: map[int]rune
    defer delete(mem)
    for c, i in seed {
        mem[i] = c
    }

    s: [dynamic]rune
    defer delete(s)
    for j in 0 ..< pw_length {
        append(&s, find_rune(v[:], &mem, pw_start + j))
    }

    ans = utf8.runes_to_string(s[:])
    ok = true
    return
}

build_intervals :: proc(seed: string, l: int) -> [dynamic]int {
    inv: [dynamic]int

    append(&inv, 0)
    append(&inv, len(seed))
    x := inv[len(inv) - 1]
    for x < l {
        x += len(inv) - 1
        append(&inv, x)
    }

    return inv
}

find_rune :: proc(v: []int, mem: ^map[int]rune, x: int) -> rune {
    if x in mem {
        return mem[x]
    }
    n := find_interval(v[:], x)
    j := x - v[n]
    c := find_rune(v, mem, 2 * (n - 1) - j)
    mem[x] = c
    return c
}

find_interval :: proc(v: []int, x: int) -> int {
    assert(len(v) > 1)
    assert(x >= v[0])
    assert(x < v[len(v) - 1])
    l := 0
    r := len(v) - 1
    for l + 1 != r {
        m := (l + r) / 2
        if x == v[l] do return l
        else if x == v[m] do return m
        else if x > v[l] && x < v[m] {
            r = m
        } else {
            l = m
        }
    }
    return l
}
