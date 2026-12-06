package main

import "core:fmt"
import "core:os"
import "core:slice"
import "core:strconv"
import "core:strings"
import "core:time"

main :: proc() {
    run_test(challenge0, "day6/dummy.txt", 6)
    run_test(challenge0, "day6/input.txt", 1655)

    run_test(challenge1, "day6/input.txt", 2379)
}

run_test :: proc(fn: proc(g: Graph) -> (ans: int, ok: bool), data_path: string, expected: int) {
    // Read file
    content, io_err := os.read_entire_file(data_path, context.allocator)
    if io_err != nil {
        fmt.printfln("Failed to read input file '%v'", data_path)
        return
    }
    defer delete(content, context.allocator)

    graph, parse_err := parse_input(content)
    defer graph_destroy(graph)

    if parse_err != nil {
        fmt.printfln("Failed to parse input file '%v': %v", data_path, parse_err)
        return
    }

    // Run
    start := time.tick_now()
    ans, fn_ok := fn(graph)
    elapsed := time.tick_since(start)

    // Report result
    if !fn_ok {
        fmt.printfln("Error (took: %v)", elapsed)
    } else if ans == expected {
        fmt.printfln("Correct answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    } else {
        fmt.printfln("Incorrect answer (was: %v, expected: %v, took: %v)", ans, expected, elapsed)
    }
}

parse_input :: proc(content: []byte) -> (g: Graph, err: Parse_Error) {
    graph_init(&g)

    content_str := string(content)
    for line in strings.split_lines_iterator(&content_str) {
        from_and_tos := strings.split(line, "-")
        if len(from_and_tos) != 2 {
            err = .Invalid_Format
            return
        }

        from_idx, ok := strconv.parse_int(from_and_tos[0])
        if !ok {
            err = .Not_A_Number
            return
        }

        for to in strings.split_iterator(&from_and_tos[1], ",") {
            to_idx, ok := strconv.parse_int(to)
            if !ok {
                err = .Not_A_Number
                return
            }
            graph_add_edge(&g, from_idx, to_idx)
        }
    }

    return
}

Parse_Error :: enum {
    None,
    Invalid_Format,
    Not_A_Number,
}

challenge0 :: proc(g: Graph) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    grid := build_grid(g)
    defer {
        for row in grid do delete(row)
        delete(grid)
    }

    length := len(grid)
    m := length / 2
    ans = grid[m][m]

    return
}

challenge1 :: proc(g: Graph) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    grid := build_grid(g)
    defer {
        for row in grid do delete(row)
        delete(grid)
    }

    pos := challenge1_impl(grid) or_return

    fmt.printfln("Coordinates: %v,%v", pos.x, pos.y)

    ans = len(grid) * pos.y + pos.x

    return
}

challenge1_impl :: proc(g: [dynamic][dynamic]int) -> (ans: [2]int, ok: bool) {
    p1, p2, p3, p2026: [2]int
    for row, y in g {
        for v, x in row {
            switch v {
            case 1:
                p1 = {y, x}
            case 2:
                p2 = {y, x}
            case 3:
                p3 = {y, x}
            case 2026:
                p2026 = {y, x}
            case:
            }
        }
    }

    n := len(g)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    flip_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    rotate_all(&p1, &p2, &p3, &p2026, n)
    if offset, ok := fits(p1, p2, p3); ok {
        return p2026 + offset, true
    }

    return
}

fits :: proc(p1, p2, p3: [2]int) -> (offset: [2]int, ok: bool) {
    exp1 := [2]int{47, 30}
    exp2 := [2]int{29, 59}
    exp3 := [2]int{56, 35}

    offset = exp1 - p1

    if p2 + offset == exp2 && p3 + offset == exp3 {
        ok = true
        return
    }

    return
}

rotate_all :: proc(p1, p2, p3, p2026: ^[2]int, n: int) {
    rotate(p1, n)
    rotate(p2, n)
    rotate(p3, n)
    rotate(p2026, n)
}

flip_all :: proc(p1, p2, p3, p2026: ^[2]int, n: int) {
    flip(p1, n)
    flip(p2, n)
    flip(p3, n)
    flip(p2026, n)
}

rotate :: proc(p: ^[2]int, n: int) {
    p.x, p.y = n - p.y - 1, p.x
}

flip :: proc(p: ^[2]int, n: int) {
    p.x = n - p.x - 1
}

build_grid :: proc(g: Graph) -> [dynamic][dynamic]int {
    grid: [dynamic][dynamic]int

    seen: map[int]struct{}
    defer delete(seen)

    // Start from a corner node
    root: int
    for n, k in g.kind {
        if k == .Corner do root = n
    }
    insert(&grid, 0, 0, root)
    seen[root] = {}

    // Fill top row
    {
        curr := root
        prev := curr
        c := 1
        done := false
        for !done {
            for next in g.conn[curr] {
                if next == prev || next in seen {
                    continue
                }
                kind := g.kind[next]
                if kind == .Corner {
                    done = true
                }
                if kind == .Corner || kind == .Edge {
                    insert(&grid, 0, c, next)
                    seen[next] = {}
                    c += 1
                    prev = curr
                    curr = next
                    break
                }
            }
        }
    }

    // Fill left column
    {
        curr := root
        prev := curr
        r := 1
        done := false
        for !done {
            for next in g.conn[curr] {
                if next == prev || next in seen {
                    continue
                }
                kind := g.kind[next]
                if kind == .Corner {
                    done = true
                }
                if kind == .Corner || kind == .Edge {
                    insert(&grid, r, 0, next)
                    seen[next] = {}
                    r += 1
                    prev = curr
                    curr = next
                    break
                }
            }
        }
    }

    // Fill the rest of the grid
    for r in 1 ..< len(grid) {
        for c in 1 ..< len(grid[0]) {
            top := grid[r][c - 1]
            left := grid[r - 1][c]

            for candidate in g.conn[top] {
                if candidate not_in seen && slice.contains(g.conn[left][:], candidate) {
                    insert(&grid, r, c, candidate)
                    seen[candidate] = {}
                    break
                }
            }
        }
    }

    return grid
}

insert :: proc(g: ^[dynamic][dynamic]int, r, c, v: int) {
    if r < 0 || c < 0 do return
    if r >= len(g^) {
        resize(g, r + 1)
    }
    if c >= len(g[r]) {
        resize(&g[r], c + 1)
    }
    g[r][c] = v
}

Graph :: struct {
    conn: map[int][dynamic]int,
    kind: map[int]Node_Kind,
}

graph_init :: proc(g: ^Graph) {
}

graph_destroy :: proc(g: Graph) {
    for k, v in g.conn {
        delete(v)
    }
    delete(g.conn)
    delete(g.kind)
}

graph_add_edge :: proc(g: ^Graph, from: int, to: int) {
    graph_add_half_edge(g, from, to)
    graph_add_half_edge(g, to, from)
}

graph_add_half_edge :: proc(g: ^Graph, from: int, to: int) {
    if from not_in g.conn {
        g.conn[from] = {}
        g.kind[from] = .None
    }
    append(&g.conn[from], to)
    switch len(g.conn[from]) {
    case 1:
        g.kind[from] = .None
    case 2:
        g.kind[from] = .Corner
    case 3:
        g.kind[from] = .Edge
    case 4:
        g.kind[from] = .Inner
    case:
    }
}

Node_Kind :: enum {
    None,
    Corner,
    Edge,
    Inner,
}
