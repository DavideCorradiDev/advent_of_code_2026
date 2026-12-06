package main

import "core:container/queue"
import "core:fmt"
import "core:math"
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

    graph := parse_input(content)
    defer graph_destroy(graph)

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

parse_input :: proc(content: []byte) -> Graph {
    g: Graph
    graph_init(&g)

    content_str := string(content)
    for line in strings.split_lines_iterator(&content_str) {
        v := slice.mapper(strings.split_multi(line, {"-", ","}), parse_or_zero)
        defer delete(v)
        for i in 1 ..< len(v) {
            if v[0] not_in g.conn do g.conn[v[0]] = {}
            append(&g.conn[v[0]], v[i])
            if v[i] not_in g.conn do g.conn[v[i]] = {}
            append(&g.conn[v[i]], v[0])
        }
    }

    return g
}

parse_or_zero :: proc(s: string) -> int {
    return strconv.parse_int(s) or_else 0
}

challenge0 :: proc(g: Graph) -> (ans: int, ok: bool) {
    // Square by construction.
    m := int(math.sqrt(f32(len(g.conn)))) - 1

    // Find a corner.
    a: int
    for k, v in g.conn {
        if len(v) == 2 {
            a = k
            break
        }
    }
    da := calc_dist(g, a)
    defer delete(da)

    // Find an opposite corner (node at distance m with 2 neighbours).
    b: int
    for k, v in g.conn {
        if len(v) == 2 && da[k] == m {
            b = k
            break
        }
    }
    db := calc_dist(g, b)
    defer delete(db)

    // Find node equidistance to both (center).
    c: int
    for k in g.conn {
        if da[k] == m && db[k] == m {
            c = k
            break
        }
    }

    return c, true
}

challenge1 :: proc(g: Graph) -> (ans: int, ok: bool) {
    pos := challenge1_impl(g) or_return
    fmt.printfln("Coordinates: %v,%v", pos.x, pos.y)

    m := int(math.sqrt(f32(len(g.conn))))
    ans = m * pos.y + pos.x
    ok = true

    return
}

challenge1_impl :: proc(g: Graph) -> (ans: [2]int, ok: bool) {
    // Square by construction.
    m := int(math.sqrt(f32(len(g.conn)))) - 1

    // Find a corner.
    a: int
    for k, v in g.conn {
        if len(v) == 2 {
            a = k
            break
        }
    }
    da := calc_dist(g, a)
    defer delete(da)

    // Find an opposite corner (node at distance m with 2 neighbours).
    b: int
    for k, v in g.conn {
        if len(v) == 2 && da[k] == m {
            b = k
            break
        }
    }
    db := calc_dist(g, b)
    defer delete(db)

    // Fit and find the coordinates of node 2026.
    p: [4][2]int
    for n, i in ([]int{1, 2, 3, 2026}) {
        p[i].x = da[n]
        p[i].y = db[n]
    }

    u := cross(p[1] - p[3], p[2] - p[3])
    v := cross(p[2] - p[3], p[0] - p[3])
    w := cross(p[0] - p[3], p[1] - p[3])

    ans = (u * [2]int{47, 30} + v * [2]int{29, 59} + w * [2]int{56, 35}) / (u + v + w)
    ok = true

    return
}

cross :: proc(a: [2]int, b: [2]int) -> int {
    return a.x * b.y - a.y * b.x
}

calc_dist :: proc(g: Graph, s: int) -> map[int]int {
    dist: map[int]int

    q: queue.Queue(int)
    queue.init(&q)
    defer queue.destroy(&q)

    queue.push_back(&q, s)
    dist[s] = 0
    for queue.len(q) > 0 {
        u := queue.pop_front(&q)
        d := dist[u]
        for n in g.conn[u] {
            if n not_in dist {
                queue.push_back(&q, n)
                dist[n] = d + 1
            }
        }
    }

    return dist
}

Graph :: struct {
    conn: map[int][dynamic]int,
}

graph_init :: proc(g: ^Graph) {}

graph_destroy :: proc(g: Graph) {
    for k, v in g.conn {
        delete(v)
    }
    delete(g.conn)
}
