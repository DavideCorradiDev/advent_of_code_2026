package main

import "core:container/queue"
import "core:fmt"
import "core:os"
import "core:time"

main :: proc() {
    run_test(challenge0, "day5/dummy.txt", 4268)
    run_test(challenge0, "day5/input.txt", 21013)

    run_test(challenge1, "day5/dummy.txt", 35332647)
    run_test(challenge1, "day5/input.txt", 39895704)
}

run_test :: proc(
    fn: proc(instructions: [dynamic]Instruction) -> (ans: int, ok: bool),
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

    instructions, parse_err := parse(content)
    defer delete(instructions)
    if parse_err != nil {
        fmt.printfln("Failed to parse input file '%v': %v", data_path, parse_err)
        return
    }

    // Run
    start := time.tick_now()
    ans, fn_ok := fn(instructions)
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

challenge0 :: proc(instructions: [dynamic]Instruction) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    seen := make(map[int]struct{})
    defer delete(seen)

    for in1 in instructions {
        v1 := execute(in1, 0)
        if v1 not_in seen {
            seen[v1] = {}
            ans += v1
        }
        for in2 in instructions {
            v2 := execute(in2, v1)
            if v2 not_in seen {
                seen[v2] = {}
                ans += v2
            }
            for in3 in instructions {
                v3 := execute(in3, v2)
                if v3 not_in seen {
                    seen[v3] = {}
                    ans += v3
                }
            }
        }
    }
    return
}

challenge1 :: proc(instructions: [dynamic]Instruction) -> (ans: int, ok: bool) {
    ans = 0
    ok = true

    seen: [10000]bool

    q: queue.Queue(int)
    queue.init(&q)
    defer queue.destroy(&q)

    queue.push_back(&q, 0)

    for queue.len(q) > 0 {
        val := queue.pop_front(&q)
        if seen[val] {
            continue
        }

        ans += val
        seen[val] = true

        for instruction in instructions {
            next_val := execute(instruction, val)
            if next_val < len(seen) {
                queue.push_back(&q, next_val)
            }
        }
    }

    return
}

parse :: proc(content: []byte) -> (instructions: [dynamic]Instruction, err: Parse_Error) {
    s := string(content)
    i := 0
    for i < len(s) {
        b := (get(s, &i) or_return)
        switch b {
        case ' ':
            continue
        case '[':
            instruction: Instruction
            r := get(s, &i) or_return
            switch r {
            case '*':
                r = get(s, &i) or_return
                n := parse_digit(r) or_return
                instruction = Multiply{n}
            case '/':
                r = get(s, &i) or_return
                n := parse_digit(r) or_return
                instruction = Divide{n}
            case 'b':
                if ((get(s, &i) or_return) == 'k' &&
                       (get(s, &i) or_return) == 's' &&
                       (get(s, &i) or_return) == 'p') {
                    instruction = Bksp{}
                } else {
                    err = .Invalid_Instruction
                }
            case 'o':
                if ((get(s, &i) or_return) == 'c' && (get(s, &i) or_return) == 't') {
                    instruction = Oct{}
                } else {
                    err = .Invalid_Instruction
                }
            case '0' ..= '9':
                n := parse_digit(r) or_return
                if (peek(s, i) or_return) == '-' {
                    i += 1
                    if (get(s, &i) or_return) == '>' {
                        m := parse_digit(get(s, &i) or_return) or_return
                        instruction = Replace{n, m}
                    } else {
                        err = .Invalid_Instruction
                    }
                } else {
                    instruction = Append{n}
                }
            case:
                err = .Invalid_Instruction
            }

            if err != nil {
                return
            }
            append(&instructions, instruction)

            if (get(s, &i) or_return) != ']' {
                err = .Missing_Closed_Bracket
                return
            }
        case:
            err = .Missing_Open_Bracket
            return
        }
    }

    return
}

peek :: proc(s: string, i: int) -> (v: u8, err: Parse_Error) {
    if i >= len(s) {
        return 0, .Incomplete_Instruction
    }

    v = s[i]
    return v, nil
}

get :: proc(s: string, i: ^int) -> (v: u8, err: Parse_Error) {
    if i^ >= len(s) {
        return 0, .Incomplete_Instruction
    }

    v = s[i^]
    i^ += 1
    return v, nil
}

parse_digit :: proc(r: u8) -> (digit: u8, err: Parse_Error) {
    if r >= '0' && r <= '9' {
        return r - '0', nil
    }
    return 0, .Invalid_Digit
}

execute :: proc(instruction: Instruction, input: int) -> (output: int) {
    switch v in instruction {
    case Append:
        output = (input * 10) + int(v.n)
    case Multiply:
        output = input * int(v.n)
    case Divide:
        output = input / int(v.n)
    case Replace:
        if input == int(v.from) {
            // Required to handle the case input == v.from == 0.
            output = int(v.to)
        } else {
            tmp := input
            pos := 1
            for tmp > 0 {
                digit := tmp % 10
                tmp /= 10
                if digit == int(v.from) {
                    output += pos * int(v.to)
                } else {
                    output += pos * digit
                }
                pos *= 10
            }
        }
    case Oct:
        tmp := input
        pos := 1
        for tmp > 0 {
            digit := tmp % 8
            tmp /= 8
            output += pos * digit
            pos *= 10
        }
    case Bksp:
        output = input / 10
    }
    return
}

Append :: struct {
    n: u8,
}

Multiply :: struct {
    n: u8,
}

Divide :: struct {
    n: u8,
}

Replace :: struct {
    from: u8,
    to:   u8,
}

Oct :: struct {}

Bksp :: struct {}

Instruction :: union {
    Append,
    Multiply,
    Divide,
    Replace,
    Oct,
    Bksp,
}

Parse_Error :: enum {
    None,
    Missing_Open_Bracket,
    Missing_Closed_Bracket,
    Invalid_Instruction,
    Invalid_Digit,
    Incomplete_Instruction,
}
