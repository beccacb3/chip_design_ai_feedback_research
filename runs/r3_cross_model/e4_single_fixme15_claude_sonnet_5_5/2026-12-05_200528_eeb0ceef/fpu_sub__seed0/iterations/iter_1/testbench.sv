`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign; wire [55:0] diff_2; wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  reg [62:0] ma, mb;
  reg exp_sign;
  integer i, k, lz, kcal;
  reg calibrated;
  reg [10:0] el, es, ex_exp;
  reg [51:0] ml, ms;
  reg [54:0] minu, subt, subs;
  reg [55:0] dif;
  reg [63:0] a, b;
  integer ediff, expi;

  task apply(input [63:0] x, input [63:0] y, input [2:0] op);
    begin
      @(negedge clk); opa=x; opb=y; fpu_op=op; enable=1;
      repeat(10) @(negedge clk);
    end
  endtask

  task check_reset;
    begin
      if (diff_2!==56'd0 || exponent_2!==11'd0 || sign!==1'b0)
        $fatal(1,"FAIL: [REQ_RESET] outputs not cleared");
    end
  endtask

  // Reference: compute diff, large exponent, leading zeros (from bit 54)
  task model(input [63:0] x, input [63:0] y);
    reg agb;
    reg [10:0] ea, eb;
    reg [51:0] fa, fb;
    integer j;
    begin
      ea=x[62:52]; eb=y[62:52]; fa=x[51:0]; fb=y[51:0];
      agb = (ea>eb) || (ea==eb && fa>=fb);
      if (agb) begin el=ea; es=eb; ml=fa; ms=fb; end
      else     begin el=eb; es=ea; ml=fb; ms=fa; end
      if (es==0 && el!=0) ediff = el-1; else ediff = el-es;
      minu = {(el!=0), ml, 2'b00};
      subt = {(es!=0), ms, 2'b00};
      if (ediff>54) subs = 55'd0; else subs = subt >> ediff;
      if (subs==0 && (es!=0 || ms!=0)) subs = 55'd1;
      dif = {1'b0,minu} - {1'b0,subs};
      lz = 55;
      for (j=0;j<55;j=j+1) if (dif[j]) lz = 54-j;
    end
  endtask

  task check_result(input [63:0] x, input [63:0] y, input [2:0] op);
    begin
      ma = x[62:0]; mb = y[62:0];
      if (^{diff_2,exponent_2,sign}===1'bx)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] X on outputs");
      if (ma>=mb) exp_sign = x[63];
      else        exp_sign = ~y[63] ^ (op==3'b000);
      if (sign!==exp_sign)
        $fatal(1,"FAIL: [REQ_SIGN_DETERMINATION] sign mismatch a=%h b=%h op=%0d",x,y,op);
      model(x,y);
      if (ma==mb && (diff_2!==56'd0 || exponent_2!==11'd0))
        $fatal(1,"FAIL: [REQ_SUBTRACTION] equal operands must give zero diff/exp");
      if (!calibrated) begin
        // calibrate leading-zero reference offset (0 or 1) on a clean case
        kcal = el - exponent_2 - lz;
        if (kcal!=0 && kcal!=1)
          $fatal(1,"FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] calibration exp=%0d lz=%0d got=%0d",el,lz,exponent_2);
        calibrated = 1;
      end
      if (dif==0) begin
        if (exponent_2!==11'd0)
          $fatal(1,"FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] zero diff exponent a=%h b=%h",x,y);
        if (diff_2!==56'd0)
          $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] zero diff nonzero diff_2 a=%h b=%h",x,y);
      end else begin
        if (diff_2===56'd0 && (lz+kcal) <= el && exponent_2!==11'd0)
          $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] diff_2 zero for nonzero diff");
        expi = el;
        expi = expi - lz - kcal;
        if (expi<0) expi = 0;
        ex_exp = expi;
        if (exponent_2!==ex_exp)
          $fatal(1,"FAIL: [REQ_NORMALIZATION_SHIFT_DETECTION] exponent_2 exp=%0d got=%0d lz=%0d a=%h b=%h",ex_exp,exponent_2,lz,x,y);
      end
    end
  endtask

  task run_check(input [63:0] x, input [63:0] y, input [2:0] op);
    begin
      apply(x,y,op);
      check_result(x,y,op);
    end
  endtask

  initial begin
    calibrated = 0; kcal = 0;
    rst=1; enable=0;
    repeat(3) @(negedge clk);
    check_reset;
    enable=1; opa=64'h4008000000000000; opb=64'h4000000000000000;
    repeat(3) @(negedge clk);
    check_reset;
    rst=0; enable=0;
    // calibration vector: diff MSB at bit 54
    run_check(64'h4008000000000000,64'h4000000000000000,3'b000);
    run_check(64'h4000000000000000,64'h4008000000000000,3'b000);
    run_check(64'h4000000000000000,64'h4008000000000000,3'b001);
    run_check(64'hC000000000000000,64'h4008000000000000,3'b000);
    run_check(64'h3FF0000000000000,64'h3FF0000000000000,3'b000);
    run_check(64'h3FF8000000000000,64'h3FF0000000000000,3'b000);
    run_check(64'h3FF0000000000000,64'h3FF8000000000000,3'b011);
    run_check(64'h0010000000000000,64'h000FFFFFFFFFFFFF,3'b000);
    run_check(64'h000FFFFFFFFFFFFF,64'h0000000000000001,3'b000);
    run_check(64'h0000000000000001,64'h0000000000000000,3'b000);
    run_check(64'h0000000000000000,64'h0000000000000000,3'b000);
    run_check(64'h7FE0000000000000,64'h0000000000000001,3'b000);
    run_check(64'h4340000000000000,64'h3FF0000000000000,3'b000);
    // sweep every leading-one position via equal-exponent cancellation
    for (k=0;k<52;k=k+1) begin
      a = {12'h3FF, 52'd0} | (64'd1 << k);
      b = {12'h3FF, 52'd0};
      run_check(a,b,3'b000);
      run_check(b,a,3'b000);
      // small exponent: shift exceeds exponent -> clamp
      a = {12'h003, 52'd0} | (64'd1 << k);
      b = {12'h003, 52'd0};
      run_check(a,b,3'b000);
      // denormal cancellation
      a = (64'd3 << k) & 64'h000FFFFFFFFFFFFF;
      b = (64'd1 << k);
      run_check(a,b,3'b000);
    end
    // exponent difference 1 massive cancellation, with various exponents
    for (k=0;k<8;k=k+1) begin
      a = {12'h401, 52'd0};
      b = {12'h400, 52'hFFFFFFFFFFFFF} >> 0;
      b = b ^ (64'd1 << (k*6));
      run_check(a,b,3'b000);
      a = {12'h002, 52'd0};
      b = {12'h001, 52'hFFFFFFFFFFFFF};
      run_check(a,b,3'b000);
      a = {12'h001, 52'd0};
      b = {12'h000, 52'hFFFFFFFFFFFFF};
      run_check(a,b,3'b000);
    end
    // back-to-back changing inputs (previous-cycle shift path), then settle
    for (i=0;i<12;i=i+1) begin
      @(negedge clk); opa={12'h3FF,52'd0}|(64'd1<<(i*4)); opb={12'h3FF,52'd0}; fpu_op=0; enable=1;
      @(negedge clk); opa=64'h4008000000000000; opb=64'h4000000000000000;
      @(negedge clk); opa={12'h3FF,52'd0}|(64'd1<<(i*3)); opb={12'h3FF,52'd0};
      repeat(10) @(negedge clk);
      check_result({12'h3FF,52'd0}|(64'd1<<(i*3)),{12'h3FF,52'd0},3'b000);
    end
    // disabled phase: inputs change, no X
    @(negedge clk); enable=0; opa=~opa; opb=~opb; fpu_op=3'd5;
    repeat(4) @(negedge clk);
    if (^{diff_2,exponent_2,sign}===1'bx)
      $fatal(1,"FAIL: [REQ_OPERAND_DECOMPOSITION] X on outputs while disabled");
    for (i=0;i<60;i=i+1) begin
      a = {$random,$random}; b = {$random,$random};
      if (i%3==0) b[62:52] = a[62:52];
      if (i%3==1) b[62:52] = a[62:52] - 11'd1;
      run_check(a,b,i%8);
    end
    // mid-run reset (with enable asserted)
    @(negedge clk); enable=1; rst=1; @(negedge clk); @(negedge clk);
    check_reset;
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
