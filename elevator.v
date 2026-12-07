module elevator (
    input        clk,
    input        rst,
    input        floor1,
    input        floor2,
    input        floor3,
    output [1:0] floor,
    output       U,
    output       D,
    output       O
);

    localparam IDLE         = 3'd0,
               MOVE_UP      = 3'd1,
               MOVE_DOWN    = 3'd2,
               DOOR_OPEN    = 3'd3,
               DOOR_CLOSING = 3'd4;

    localparam MOVE_TIME = 4'd4;   // counts 0..4 = 5 ticks
    localparam DOOR_TIME = 4'd9;   // counts 0..9 = 10 ticks

    reg [2:0] state, next_state;
    reg [1:0] cur_floor;
    reg [2:0] pending;
    reg [3:0] count;

    assign U     = (state == MOVE_UP);
    assign D     = (state == MOVE_DOWN);
    assign O     = (state == DOOR_OPEN);
    assign floor = cur_floor;

    // T = 1 when the stopwatch has finished
    wire T = (state == DOOR_OPEN) ? (count == DOOR_TIME) :
             (state == MOVE_UP || state == MOVE_DOWN) ? (count == MOVE_TIME) :
             1'b1;

    // Questions the operator asks
    wire [1:0] idx   = cur_floor - 2'd1;
    wire       here  = pending[idx];
    wire       above = (cur_floor == 2'd1 && (pending[1] | pending[2])) ||
                       (cur_floor == 2'd2 &&  pending[2]);
    wire       below = (cur_floor == 2'd3 && (pending[0] | pending[1])) ||
                       (cur_floor == 2'd2 &&  pending[0]);

    wire [1:0] nf_up   = cur_floor + 2'd1;
    wire [1:0] nf_down = cur_floor - 2'd1;

    // Block 1: happens on every clock tick
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state     <= IDLE;
            cur_floor <= 2'd1;
            pending   <= 3'b000;
            count     <= 4'd0;
        end else begin
            state <= next_state;

            if (state != next_state || T) count <= 4'd0;
            else                          count <= count + 4'd1;

            if (state == MOVE_UP   && T) cur_floor <= nf_up;
            if (state == MOVE_DOWN && T) cur_floor <= nf_down;

            if (floor1) pending[0] <= 1'b1;
            if (floor2) pending[1] <= 1'b1;
            if (floor3) pending[2] <= 1'b1;
            if (state == DOOR_OPEN) pending[idx] <= 1'b0;
        end
    end

    // Block 2: decides what comes next (no clock)
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if      (here)  next_state = DOOR_OPEN;
                else if (above) next_state = MOVE_UP;
                else if (below) next_state = MOVE_DOWN;
            end

            MOVE_UP: begin
                if (T) begin
                    if      (pending[nf_up - 2'd1]) next_state = DOOR_OPEN;
                    else if (nf_up == 2'd3)         next_state = IDLE;
                end
            end

            MOVE_DOWN: begin
                if (T) begin
                    if      (pending[nf_down - 2'd1]) next_state = DOOR_OPEN;
                    else if (nf_down == 2'd1)         next_state = IDLE;
                end
            end

            DOOR_OPEN:    if (T) next_state = DOOR_CLOSING;
            DOOR_CLOSING: next_state = IDLE;
            default:      next_state = IDLE;
        endcase
    end

endmodule
