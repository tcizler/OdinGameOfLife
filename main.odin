package game

import "core:thread"
import "core:fmt"
import rl "vendor:raylib"
import "core:time"
import "core:math/rand"
import sa "core:container/small_array"
//import "core:strings"
//import "core:strconv"

WINDOW_H :: 900
WINDOW_W :: 1600
MATRIX_H :: 90
MATRIX_W :: 160

Game_speed :: enum i64 {
    NORMAL = 100_000_000,
    DOUBLE = 50_000_000,
    QUADRUPLE = 25_000_000,
    MAX = 12_500_000,
    CRAZY = 1,
}

GameState :: struct {
    curr_matrix : [MATRIX_H][MATRIX_W]bool,
    last_logic_update : time.Time,
    paused : bool,
    one_tick : bool,
    draw_ui : bool,
    tick_delay : time.Duration,
    curr_generation : int,
}

UIClickBox :: struct {
    x : int,
    y : int,
    height : int,
    width : int,
    call : proc(arg : string),
    call_arg : string,
}

gs : GameState = {}
clickboxes := init_ui_clickboxes()

init_game_state :: proc() {
    gs.curr_generation = 0
    gs.paused = false
    gs.one_tick = false
    gs.draw_ui = true
    gs.tick_delay = time.Duration(Game_speed.NORMAL)
}

init_ui_clickboxes :: proc() -> sa.Small_Array(100,UIClickBox){
    clickboxes : sa.Small_Array(100, UIClickBox)
    sa.append(&clickboxes, UIClickBox{118,20,20,25,set_game_speed,"1x"})
    sa.append(&clickboxes, UIClickBox{158,20,20,30,set_game_speed,"2x"})
    sa.append(&clickboxes, UIClickBox{198,20,20,30,set_game_speed,"4x"})
    sa.append(&clickboxes, UIClickBox{238,20,20,30,set_game_speed,"8x"})
    return clickboxes
}

main :: proc() {
	rl.SetConfigFlags({.VSYNC_HINT})
	rl.InitWindow(WINDOW_W,WINDOW_H,"Game of life")

    init_game_state()
    ui_click_arr := init_ui_clickboxes()
    // seed a test oscillator
    gs.curr_matrix[45][80] = true
    gs.curr_matrix[45][81] = true
    gs.curr_matrix[45][79] = true

    gs.curr_matrix[5][5] = true
    gs.curr_matrix[6][6] = true
    gs.curr_matrix[7][6] = true
    gs.curr_matrix[7][5] = true
    gs.curr_matrix[7][4] = true

    

    //curr_matrix = give_random_seed(8)

	for !rl.WindowShouldClose() {
        
        handle_input()

        if !gs.paused && time.since(gs.last_logic_update) > gs.tick_delay{
            gs.last_logic_update = time.now()
            gs.curr_matrix = proces_matrix(gs.curr_matrix)
            gs.curr_generation += 1
        }
        
        if gs.one_tick {
            gs.paused = true
        }

        // TODO: Draw the generation number on screen
        rl.BeginDrawing()
        rl.DrawRectangle(0,0,WINDOW_W,WINDOW_H,rl.BLACK)
        draw_matrix(gs.curr_matrix,rl.GREEN)

        if (gs.draw_ui) {
            rl.DrawRectangle(18, 20, 248, 20,rl.DARKGRAY) //76
            rl.DrawFPS(20,20)
            if gs.tick_delay == time.Duration(Game_speed.NORMAL) {
                rl.DrawRectangle(120, 20, 20, 20, rl.LIGHTGRAY) 
            } else if gs.tick_delay == time.Duration(Game_speed.DOUBLE) {
                rl.DrawRectangle(159, 20, 26, 20, rl.LIGHTGRAY) 
            } else if gs.tick_delay == time.Duration(Game_speed.QUADRUPLE) {
                rl.DrawRectangle(199, 20, 26, 20, rl.LIGHTGRAY) 
            } else if gs.tick_delay == time.Duration(Game_speed.MAX) {
                rl.DrawRectangle(239, 20, 26, 20, rl.LIGHTGRAY) 
            }
            rl.DrawText(cstring("1x"),120,20,20,rl.LIME)
            rl.DrawText(cstring("2x"),160,20,20,rl.LIME)
            rl.DrawText(cstring("4x"),200,20,20,rl.LIME)
            rl.DrawText(cstring("8x"),240,20,20,rl.LIME)

            if gs.paused {
                rl.DrawText(cstring("PAUSED"), 740, 20, 30, rl.LIME)
            }   

        }
        rl.EndDrawing()
        
	}

	rl.CloseWindow()
}


proces_matrix :: proc(curr_matrix: [MATRIX_H][MATRIX_W]bool) -> [MATRIX_H][MATRIX_W]bool{
    new_matrix : [MATRIX_H][MATRIX_W]bool
    for i := 0; i < MATRIX_H; i += 1 {
        for j := 0; j < MATRIX_W; j += 1 {
            neighbours_alive := count_cell_neighbours(curr_matrix,i,j)
            if neighbours_alive < 2 && curr_matrix[i][j] {
                new_matrix[i][j] = false     
            } else if (neighbours_alive == 2 || neighbours_alive == 3) && curr_matrix[i][j] {
                new_matrix[i][j] = true
            } else if neighbours_alive > 3 && curr_matrix[i][j]{
                new_matrix[i][j] = false
            } else if !curr_matrix[i][j] && neighbours_alive == 3 { 
                new_matrix[i][j] = true
            }
        }
    }
    return new_matrix
}

count_cell_neighbours :: proc(board: [MATRIX_H][MATRIX_W]bool, x: int, y: int) -> int {
    count := 0
    if x > 0 && y > 0 && board[x-1][y-1] {
        count += 1
    }
    if x > 0 && board[x-1][y] {
        count += 1
    }
    if x > 0 && y < MATRIX_W -1 && board[x-1][y+1] {
        count += 1
    }
    if y > 0 && board[x][y-1] {
        count += 1
    }
    if y < MATRIX_W -1 && board[x][y+1] {
        count += 1
    }
    if x < MATRIX_H -1 && y > 0 && board[x+1][y-1] {
        count += 1
    }
    if x < MATRIX_H -1 && board[x+1][y] {
        count += 1
    }
    if x < MATRIX_H -1 && y < MATRIX_W -1 && board[x+1][y+1] {
        count += 1
    }
    return count
}


draw_matrix :: proc(curr_matrix: [MATRIX_H][MATRIX_W]bool, cell_color: rl.Color) {
    cell_H : i32 = WINDOW_H / MATRIX_H
    cell_W : i32 = WINDOW_W / MATRIX_W
    for i : i32 = 0; i < MATRIX_H; i += 1 {
        for j : i32 = 0; j < MATRIX_W; j += 1 {
            if curr_matrix[i][j] {
                rl.DrawRectangle(j * cell_W, i * cell_H, cell_W, cell_H, cell_color)
            }
        }
    }

}

give_random_seed :: proc(chance: int) -> [MATRIX_H][MATRIX_W]bool {
    new_matrix : [MATRIX_H][MATRIX_W]bool
    for i : i32 = 0; i < MATRIX_H; i += 1 {
        for j : i32 = 0; j < MATRIX_W; j += 1 {
            if rand.int_max(chance) == 0 {
                new_matrix[i][j] = true
            }
        }
    }    
    return new_matrix
}

resurrect_cell_at :: proc(curr_matrix: ^[MATRIX_H][MATRIX_W]bool, x: int, y: int) {
    cell_W : int = x /(WINDOW_H / MATRIX_H)
    cell_H : int = y /(WINDOW_W / MATRIX_W)
    //fmt.println((x/cell_H),(y/cell_W))
    curr_matrix[clamp(cell_H,0,MATRIX_H - 1)][clamp(cell_W, 0, MATRIX_W - 1)] = true

}

handle_input :: proc() {
    if rl.IsKeyPressedRepeat(rl.KeyboardKey.RIGHT) || rl.IsKeyPressed(rl.KeyboardKey.RIGHT) {
        gs.paused = false
        gs.one_tick = true
    }

    if rl.IsKeyPressed(rl.KeyboardKey.SPACE) {
        if !gs.paused {
            gs.paused = true
        } else if gs.paused {
            gs.paused = false
            gs.one_tick = false
        }
    }
    if rl.IsKeyPressed(rl.KeyboardKey.H) {
        if !gs.draw_ui {
            gs.draw_ui = true
        } else if gs.draw_ui {
            gs.draw_ui = false
        }
    }

    if rl.IsKeyPressed(rl.KeyboardKey.ONE) {
        set_game_speed("1x")
    }
    if rl.IsKeyPressed(rl.KeyboardKey.TWO) {
        set_game_speed("2x")
    }
    if rl.IsKeyPressed(rl.KeyboardKey.THREE) {
        set_game_speed("4x")
    }
    if rl.IsKeyPressed(rl.KeyboardKey.FOUR) {
        set_game_speed("8x")
    }

    if rl.IsMouseButtonPressed(rl.MouseButton.LEFT) {
        mouseX := int(rl.GetMouseX())
        mouseY := int(rl.GetMouseY())
        for i := 0; i < clickboxes.len; i += 1 {
            if is_point_in_rect(mouseX, mouseY, sa.get(clickboxes, i).x, sa.get(clickboxes, i).y, sa.get(clickboxes, i).width, sa.get(clickboxes, i).height) {
                //fmt.println("inside!")
                sa.get(clickboxes, i).call(sa.get(clickboxes, i).call_arg)
                return
            }
        }
    }


    //TODO: Mouse should take into account drag between frames
    if rl.IsMouseButtonDown(rl.MouseButton.LEFT) {
        mouseX := int(rl.GetMouseX())
        mouseY := int(rl.GetMouseY())
        //fmt.println(rl.GetMouseX(),rl.GetMouseY())
        resurrect_cell_at(&gs.curr_matrix, mouseX, mouseY)
    }
}

set_game_speed :: proc(arg: string) {
    switch arg {
        case "1x":
            gs.tick_delay = time.Duration(Game_speed.NORMAL) 
        case "2x":
            gs.tick_delay = time.Duration(Game_speed.DOUBLE)
        case "4x":
            gs.tick_delay = time.Duration(Game_speed.QUADRUPLE)
        case "8x":
            gs.tick_delay = time.Duration(Game_speed.MAX) 
    }
    gs.paused = false
}

is_point_in_rect :: proc(pointX: int, pointY: int, rectX: int, rectY: int, rectW: int, rectH: int) -> bool {
    if pointX > rectX && pointX < (rectX + rectW) && pointY > rectY && pointY < (rectY + rectH)
    {
        return true
    }
    return false
}