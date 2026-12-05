`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign; wire [55:0] diff_2; wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  reg [55:0] pd; reg [10:0] pe; reg ps;
  integer i;

  task apply(input [63:0] a, input [63:0] b, input [2:0] op);
    begin
      @(negedge clk); opa=a; opb=b; fpu_op=op; enable=1;
      repeat(10) @(negedge clk);
    end
  endtask

  task stable_check(input [63:0] a, input [63:0] b, input [2:0] op);
    begin
      apply(a,b,op);
      pd=diff_2; pe=exponent_2; ps=sign;
      repeat(3) begin
        @(negedge clk);
        if (pd!==diff_2 || pe!==exponent_2 || ps!==sign)
          $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] outputs unstable for constant inputs");
      end
      if (^{diff_2,exponent_2,sign}===1'bx)
        $fatal(1,"FAIL: [REQ_SUBTRACTION] X on outputs");
      if (a[62:0]==b[62:0] && diff_2!==56'd0)
        $fatal(1,"FAIL: [REQ_SUBTRACTION] equal operands must give zero diff");
      if (a[62:0]==b[62:0] && exponent_2!==11'd0)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] equal operands exponent must be zero");
      if (a[62:0]>b[62:0] && sign!==a[63])
        $fatal(1,"FAIL: [REQ_SIGN_DETERMINATION] sign must follow opa when a>b");
      if (a[62:0]<b[62:0] && sign!==(~b[63] ^ (op==3'b000)))
        $fatal(1,"FAIL: [REQ_SIGN_DETERMINATION] sign for a<b");
    end
  endtask

  task check_reset;
    begin
      if (diff_2!==56'd0 || exponent_2!==11'd0 || sign!==1'b0)
        $fatal(1,"FAIL: [REQ_RESET] outputs not cleared");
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
    stable_check(64'h4008000000000000,64'h4000000000000000,3'b000);
    stable_check(64'h4000000000000000,64'h4008000000000000,3'b000);
    stable_check(64'h4000000000000000,64'h4008000000000000,3'b001);
    stable_check(64'hC000000000000000,64'h4008000000000000,3'b000);
    stable_check(64'h3FF0000000000000,64'h3FF0000000000000,3'b000);
    stable_check(64'h3FF8000000000000,64'h3FF0000000000000,3'b000);
    stable_check(64'h3FF0000000000000,64'h3FF8000000000000,3'b000);
    stable_check(64'h0010000000000000,64'h000FFFFFFFFFFFFF,3'b000);
    stable_check(64'h000FFFFFFFFFFFFF,64'h0000000000000001,3'b000);
    stable_check(64'h0000000000000001,64'h0000000000000000,3'b000);
    stable_check(64'h7FE0000000000000,64'h0000000000000001,3'b000);
    stable_check(64'h3FF0000000000001,64'h3FF0000000000000,3'b000);
    stable_check(64'h4340000000000000,64'h3FF0000000000000,3'b000);
    for (i=0;i<30;i=i+1)
      stable_check({$random,$random},{$random,$random},i%8);
    // mid-run reset
    @(negedge clk); rst=1; @(negedge clk); @(negedge clk);
    check_reset;
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
