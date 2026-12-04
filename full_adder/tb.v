module tb;
  reg a, b, cin;
  wire sum, cout;
  integer i;

  full_adder dut(.a(a), .b(b), .cin(cin), .sum(sum), .cout(cout));

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb);
    for (i = 0; i < 8; i = i + 1) begin
      {a, b, cin} = i;
      #10;
      if ({cout, sum} == a + b + cin)
        $display("PASS: %b %b %b -> cout=%b sum=%b", a, b, cin, cout, sum);
      else
        $display("FAIL: %b %b %b -> cout=%b sum=%b", a, b, cin, cout, sum);
    end
    $finish;
  end
endmodule
