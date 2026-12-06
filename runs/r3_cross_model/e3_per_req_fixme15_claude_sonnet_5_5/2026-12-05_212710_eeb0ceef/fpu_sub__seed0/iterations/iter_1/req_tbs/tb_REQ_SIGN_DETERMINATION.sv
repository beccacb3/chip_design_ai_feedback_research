module tb_REQ_SIGN_DETERMINATION;
  reg clk = 0, rst = 1, enable = 0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk), .rst(rst), .enable(enable), .opa(opa), .opb(opb),
              .fpu_op(fpu_op), .sign(sign), .diff_2(diff_2), .exponent_2(exponent_2));

  always #5 clk = ~clk;

  task automatic run(input [63:0] a, input [63:0] b, input [2:0] op);
    reg agteb;
    reg exp_sign;
    begin
      agteb = (a[62:52] > b[62:52]) ||
              ((a[62:52] == b[62:52]) && (a[51:0] >= b[51:0]));
      exp_sign = agteb ? a[63] : ((!b[63]) ^ (op == 3'b000));
      @(negedge clk);
      opa = a; opb = b; fpu_op = op; enable = 1;
      repeat (4) @(negedge clk);
      if (sign !== exp_sign)
        $fatal(1, "FAIL: [REQ_SIGN_DETERMINATION] a=%h b=%h op=%0d sign=%b exp=%b",
               a, b, op, sign, exp_sign);
    end
  endtask

  integer i;
  reg [63:0] ra, rb;
  initial begin
    opa = 0; opb = 0; fpu_op = 0;
    repeat (3) @(negedge clk);
    rst = 0;
    // a > b, positive and negative opa
    run(64'h4010000000000000, 64'h3FF0000000000000, 0);
    run(64'hC010000000000000, 64'h3FF0000000000000, 0);
    run(64'hC010000000000000, 64'hBFF0000000000000, 1);
    run(64'h4010000000000000, 64'hBFF0000000000000, 3);
    // equal magnitude -> a>=b
    run(64'h3FF0000000000000, 64'h3FF0000000000000, 0);
    run(64'hBFF0000000000000, 64'h3FF0000000000000, 0);
    // mantissa-only comparison
    run(64'h3FF8000000000000, 64'h3FF4000000000000, 0);
    run(64'h3FF4000000000000, 64'h3FF8000000000000, 0);
    run(64'h3FF4000000000000, 64'hBFF8000000000000, 0);
    run(64'h3FF4000000000000, 64'h3FF8000000000000, 1);
    run(64'h3FF4000000000000, 64'hBFF8000000000000, 1);
    // a < b, subtraction, b sign positive/negative
    run(64'h3FF0000000000000, 64'h4010000000000000, 0);
    run(64'h3FF0000000000000, 64'hC010000000000000, 0);
    // a < b, other ops
    for (i = 1; i < 8; i = i + 1) begin
      run(64'h3FF0000000000000, 64'h4010000000000000, i[2:0]);
      run(64'hBFF0000000000000, 64'hC010000000000000, i[2:0]);
      run(64'h3FF0000000000000, 64'hC010000000000000, i[2:0]);
    end
    // random
    for (i = 0; i < 200; i = i + 1) begin
      ra = {$random, $random};
      rb = {$random, $random};
      if (i % 3 == 0) rb[62:52] = ra[62:52];
      run(ra, rb, $random);
    end
    $display("PASS: [REQ_SIGN_DETERMINATION]");
    $finish;
  end
endmodule
