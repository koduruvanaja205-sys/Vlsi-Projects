`timescale 1ns/1ps
module tb_elevator;
    reg  clk = 0, rst = 1;
    reg  floor1 = 0, floor2 = 0, floor3 = 0;
    wire [1:0] floor;
    wire U, D, O;
    integer fail = 0;

    elevator dut (.clk(clk), .rst(rst), .floor1(floor1), .floor2(floor2),
                  .floor3(floor3), .floor(floor), .U(U), .D(D), .O(O));

    always #5 clk = ~clk;   // 1 cycle = 10 time units

    // Safety check 1: door must never be open while moving
    always @(posedge clk)
        if (O && (U || D)) begin
            $display("FAIL: door open while moving at %0t", $time);
            fail = fail + 1;
        end

    // Safety check 2: U and D must never be high together
    always @(posedge clk)
        if (U && D) begin
            $display("FAIL: U and D both high at %0t", $time);
            fail = fail + 1;
        end

    // Press a button for one clock cycle
    task press(input integer f);
        begin
            @(negedge clk);
            if (f == 1) floor1 = 1;
            if (f == 2) floor2 = 1;
            if (f == 3) floor3 = 1;
            @(negedge clk);
            floor1 = 0; floor2 = 0; floor3 = 0;
        end
    endtask

    // Wait until the door opens, then check the floor
    task expect_open(input integer f);
        integer n;
        begin
            n = 0;
            while (!O && n < 200) begin @(negedge clk); n = n + 1; end
            if (O && floor == f) $display("PASS: door opened at floor %0d", f);
            else begin
                $display("FAIL: expected door open at floor %0d, got floor=%0d O=%b", f, floor, O);
                fail = fail + 1;
            end
        end
    endtask

    // Count how many cycles the door stays open (should be 10)
    task check_door_time;
        integer n;
        begin
            n = 0;
            while (O) begin @(negedge clk); n = n + 1; end
            if (n == 10) $display("PASS: door open for 10 cycles");
            else begin
                $display("FAIL: door open for %0d cycles, expected 10", n);
                fail = fail + 1;
            end
            repeat (3) @(negedge clk);
        end
    endtask

    // Wait until the door has closed and the elevator is idle
    task wait_closed;
        begin
            while (O) @(negedge clk);
            repeat (3) @(negedge clk);
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_elevator);

        // Reset
        repeat (2) @(negedge clk);
        rst = 0;
        @(negedge clk);
        if (floor == 1 && !U && !D && !O) $display("PASS: reset state");
        else begin $display("FAIL: reset state"); fail = fail + 1; end

        // Test 1: floor 1 -> 3, also check the door time
        $display("Test 1: go to floor 3");
        press(3); expect_open(3); check_door_time;

        // Test 2: floor 3 -> 1
        $display("Test 2: go to floor 1");
        press(1); expect_open(1); wait_closed;

        // Test 3: press floor 2 while moving to 3 (should stop at 2, then 3)
        $display("Test 3: floor 3 request, floor 2 pressed while moving");
        press(3); @(negedge clk); press(2);
        expect_open(2); wait_closed;
        expect_open(3); wait_closed;

        // Test 4: press the current floor
        $display("Test 4: current floor pressed");
        press(3); expect_open(3); wait_closed;

        // Test 5: going down, floor 2 pressed on the way
        $display("Test 5: floor 1 request, floor 2 pressed while moving down");
        press(1); @(negedge clk); press(2);
        expect_open(2); wait_closed;
        expect_open(1); wait_closed;

        // Test 6: two buttons in the same cycle (floors 2 and 3 from floor 1)
        $display("Test 6: floors 2 and 3 pressed together");
        @(negedge clk); floor2 = 1; floor3 = 1;
        @(negedge clk); floor2 = 0; floor3 = 0;
        expect_open(2); wait_closed;
        expect_open(3); wait_closed;

        // Test 7: reset in the middle of a move
        $display("Test 7: reset while moving");
        press(1);
        repeat (3) @(negedge clk);
        rst = 1; repeat (2) @(negedge clk); rst = 0;
        @(negedge clk);
        if (floor == 1 && !U && !D && !O) $display("PASS: reset mid-move");
        else begin $display("FAIL: reset mid-move"); fail = fail + 1; end

        if (fail == 0) $display("ALL TESTS PASSED");
        else           $display("%0d FAILURES", fail);
        $finish;
    end
endmodule
