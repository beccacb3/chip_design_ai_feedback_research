module tb_REQ_SUBTRACTION;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk = ~clk;

  // Apply operands with enable held high; wait enough cycles for the pipeline to settle
  task automatic run(input [63:0] a, input [63:0] b);
    begin
      @(negedge clk);
      opa = a; opb = b; enable = 1;
      repeat (16) @(negedge clk);
    end
  endtask

  // Same-exponent subtraction check, a mantissa >= b mantissa
  task automatic chk(input [10:0] e, input [51:0] ma, input [51:0] mb);
    reg [55:0] ra, rb, d, exp_d;
    reg [10:0] exp_e;
    integer lz, i;
    reg found;
    begin
      run({1'b0,e,ma}, {1'b0,e,mb});
      ra = {1'b1, ma, 3'b0};
      rb = {1'b1, mb, 3'b0};
      d = ra - rb;
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx || sign === 1'bx)
        $fatal(1, "FAIL: [REQ_SUBTRACTION] outputs contain X/Z");
      if (d == 0) begin
        if (diff_2 !== 56'd0)
          $fatal(1, "FAIL: [REQ_SUBTRACTION] equal operands diff_2 not zero: %h", diff_2);
      end else begin
        lz = 0; found = 0;
        for (i = 55; i >= 0; i = i - 1)
          if (!found && d[i]) begin
            lz = 55 - i;
            found = 1;
          end
        exp_d = d << lz;
        exp_e = e - lz;
        if (diff_2 !== exp_d)
          $fatal(1, "FAIL: [REQ_SUBTRACTION] diff_2 mismatch got %h exp %h", diff_2, exp_d);
        if (diff_2[55] !== 1'b1)
          $fatal(1, "FAIL: [REQ_SUBTRACTION] result not normalized");
        if (sign !== 1'b0)
          $fatal(1, "FAIL: [REQ_SUBTRACTION] sign not positive");
        if (exponent_2 !== exp_e)
          $fatal(1, "FAIL: [REQ_SUBTRACTION] exponent got %h exp %h", exponent_2, exp_e);
      end
    end
  endtask

  initial begin
    repeat (4) @(negedge clk);
    rst = 0;
    repeat (2) @(negedge clk);
    // positive results
    chk(11'h400, 52'h8000000000000, 52'h0000000000000);
    chk(11'h400, 52'hFFFFFFFFFFFFF, 52'h0000000000000);
    chk(11'h3FF, 52'h4000000000000, 52'h2000000000000);
    chk(11'h500, 52'h0000000000001, 52'h0000000000000);
    chk(11'h401, 52'hABCDEF0123456, 52'h123456789ABCD);
    chk(11'h7F0, 52'hFFFFFFFFFFFFF, 52'hFFFFFFFFFFFFE);
    // equal operands
    chk(11'h400, 52'h0, 52'h0);
    chk(11'h3FF, 52'h5555555555555, 52'h5555555555555);
    chk(11'h7FE, 52'hFFFFFFFFFFFFF, 52'hFFFFFFFFFFFFF);
    chk(11'h001, 52'h123456789ABCD, 52'h123456789ABCD);
    $display("PASS: [REQ_SUBTRACTION]");
    $finish;
  end
endmodule
