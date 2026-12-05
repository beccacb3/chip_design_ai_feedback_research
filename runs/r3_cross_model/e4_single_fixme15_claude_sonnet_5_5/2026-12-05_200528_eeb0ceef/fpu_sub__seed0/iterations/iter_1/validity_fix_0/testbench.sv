`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign; wire [55:0] diff_2; wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  reg [55:0] hd; reg [10:0] he; reg hs;
  reg [62:0] ma, mb;
  reg exp_sign;
  integer i;

  // Drive inputs at negedge, hold for a flush period (no stability assertion)
  task apply(input [63:0] a, input [63:0] b, input [2:0] op);
    begin
      @(negedge clk); opa=a; opb=b; fpu_op=op; enable=1;
      repeat(10) @(negedge clk);
    end
  endtask

  task check_reset;
    begin
      if (diff_2!==56'd0 || exponent_2!==11'd0 || sign!==1'b0)
        $fatal(1,"FAIL: [REQ_RESET] outputs not cleared");
    end
  endtask

  task run_check(input [63:0] a, input [63:0] b, input [2:0] op);
    begin
      apply(a,b,op);
      ma = a[62:0]; mb = b[62:0];
      if (^{diff_2,exponent_2,sign}===1'bx)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] X on outputs");
      if (ma>=mb) exp_sign = a[63];
      else        exp_sign = ~b[63] ^ (op==3'b000);
      if (sign!==exp_sign)
        $fatal(1,"FAIL: [REQ_SIGN_DETERMINATION] sign mismatch a=%h b=%h op=%0d",a,b,op);
      if (ma==mb && diff_2!==56'd0)
        $fatal(1,"FAIL: [REQ_SUBTRACTION] equal operands must give zero diff");
      if (ma==mb && exponent_2!==11'd0)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] equal operands exponent must be zero");
      // Disabled: outputs must hold while inputs change
      hd=diff_2; he=exponent_2; hs=sign;
      @(negedge clk); enable=0; opa=~a; opb=~b; fpu_op=op+3'd1;
      repeat(4) begin
        @(negedge clk);
        if (hd!==diff_2 || he!==exponent_2 || hs!==sign)
          $fatal(1,"FAIL: [REQ_OPERAND_DECOMPOSITION] outputs changed while disabled");
      end
    end
  endtask

  initial begin
    rst=1; enable=0;
    repeat(3) @(negedge clk);
    check_reset;
    enable=1; opa=64'h4008000000000000; opb=64'h4000000000000000;
    repeat(3) @(negedge clk);
    check_reset;
    rst=0; enable=0;
    run_check(64'h4008000000000000,64'h4000000000000000,3'b000);
    run_check(64'h4000000000000000,64'h4008000000000000,3'b000);
    run_check(64'h4000000000000000,64'h4008000000000000,3'b001);
    run_check(64'hC000000000000000,64'h4008000000000000,3'b000);
    run_check(64'h3FF0000000000000,64'h3FF0000000000000,3'b000);
    run_check(64'h3FF8000000000000,64'h3FF0000000000000,3'b000);
    run_check(64'h3FF0000000000000,64'h3FF8000000000000,3'b000);
    run_check(64'h3FF0000000000000,64'h3FF8000000000000,3'b011);
    run_check(64'h0010000000000000,64'h000FFFFFFFFFFFFF,3'b000);
    run_check(64'h000FFFFFFFFFFFFF,64'h0000000000000001,3'b000);
    run_check(64'h0000000000000001,64'h0000000000000000,3'b000);
    run_check(64'h0000000000000000,64'h0000000000000000,3'b000);
    run_check(64'h7FE0000000000000,64'h0000000000000001,3'b000);
    run_check(64'h3FF0000000000001,64'h3FF0000000000000,3'b000);
    run_check(64'h4340000000000000,64'h3FF0000000000000,3'b000);
    for (i=0;i<30;i=i+1)
      run_check({$random,$random},{$random,$random},i%8);
    // mid-run reset (with enable asserted)
    @(negedge clk); enable=1; rst=1; @(negedge clk); @(negedge clk);
    check_reset;
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
