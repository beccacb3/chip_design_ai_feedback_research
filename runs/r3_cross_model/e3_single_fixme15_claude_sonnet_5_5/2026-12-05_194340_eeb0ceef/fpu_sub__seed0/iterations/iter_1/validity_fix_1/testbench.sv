`timescale 1ns/1ps
module tb;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa=0, opb=0;
  reg [2:0] fpu_op=0;
  wire sign; wire [55:0] diff_2; wire [10:0] exponent_2;
  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));
  always #5 clk=~clk;

  localparam SETTLE = 24;
  reg e_sign; reg [55:0] e_diff; reg [10:0] e_exp;

  task model(input [63:0] a, input [63:0] b, input [2:0] op);
    reg [10:0] ea, eb, el, es, ed, ex;
    reg [51:0] ma, mb, ml, ms;
    reg agteb, sdn, ldn, lnsd, snz;
    reg [55:0] minu, subt, d;
    reg [54:0] d55, dn55;
    integer sh, i, found, ee;
    begin
      ea=a[62:52]; eb=b[62:52]; ma=a[51:0]; mb=b[51:0];
      agteb = (ea>eb) || (ea==eb && ma>=mb);
      e_sign = agteb ? a[63] : ((~b[63]) ^ (op==3'b000));
      if (agteb) begin el=ea; es=eb; ml=ma; ms=mb; end
      else begin el=eb; es=ea; ml=mb; ms=ma; end
      sdn=(es==0); ldn=(el==0); lnsd=(!ldn && sdn);
      snz=(es>0)||(ms!=0);
      ed = lnsd ? (el-es-1) : (el-es);
      minu={1'b0,~ldn,ml,2'b00}; subt={1'b0,~sdn,ms,2'b00};
      if (ed>=56) subt=0; else subt=subt>>ed;
      if (subt==0 && snz) subt=56'd1;
      d=minu-subt;
      d55=d[54:0];
      sh=0; found=0;
      for (i=54;i>=0;i=i-1) if(!found) begin
        if (d55[i]) found=1; else sh=sh+1;
      end
      ee=el;
      if (sh>ee) begin dn55=d55<<ee; ex=0; end
      else begin dn55=d55<<sh; ex=el-sh; end
      if (sh==55) ex=0;
      e_exp=ex; e_diff={1'b0,dn55};
      if (!ldn && ex==0) e_diff={2'b00,dn55[54:1]};
    end
  endtask

  task compare(input [255:0] nm);
    begin
      if (sign!==e_sign)
        $fatal(1,"FAIL: [REQ_SIGN_DETERMINATION] %0s sign got %b expected %b",nm,sign,e_sign);
      if (exponent_2!==e_exp)
        $fatal(1,"FAIL: [REQ_NORMALIZATION_AND_EXPONENT_ADJUSTMENT] %0s exponent got %h expected %h",nm,exponent_2,e_exp);
      if (diff_2!==e_diff)
        $fatal(1,"FAIL: [REQ_FINAL_RESULT_COMPOSITION] %0s diff got %h expected %h",nm,diff_2,e_diff);
    end
  endtask

  task chk(input [63:0] a, input [63:0] b, input [2:0] op, input [255:0] nm);
    begin
      opa=a; opb=b; fpu_op=op; enable=1;
      repeat(SETTLE) @(negedge clk);
      model(a,b,op);
      compare(nm);
      @(negedge clk);
      compare(nm);
    end
  endtask

  task do_reset(input en);
    begin
      opa=64'h4008000000000000; opb=64'h3ff0000000000000; enable=en; rst=1;
      repeat(3) @(negedge clk);
      if (sign!==1'b0 || diff_2!==56'd0 || exponent_2!==11'd0)
        $fatal(1,"FAIL: [REQ_RESET] outputs not zero en=%b",en);
      rst=0;
    end
  endtask

  integer k;
  reg [63:0] ra, rb;
  initial begin
    do_reset(0);
    do_reset(1);
    rst=1; enable=0; repeat(2) @(negedge clk); rst=0;
    enable=0; opa=64'h4000000000000000; opb=64'h3ff0000000000000;
    repeat(SETTLE) @(negedge clk);
    if (diff_2!==56'd0 || exponent_2!==11'd0)
      $fatal(1,"FAIL: [REQ_OPERAND_DECOMPOSITION] disabled pipeline changed outputs");
    // hand-computed: 3.0-1.0 = 2.0 -> exp 0x400, diff 0x40000000000000
    chk(64'h4008000000000000,64'h3ff0000000000000,0,"a>b");
    if (exponent_2!==11'h400 || diff_2!==56'h40000000000000)
      $fatal(1,"FAIL: [REQ_SUBTRACTION] 3.0-1.0 hand value mismatch diff %h exp %h",diff_2,exponent_2);
    chk(64'h3ff0000000000000,64'h4008000000000000,0,"a<b sub");
    chk(64'h3ff0000000000000,64'h4008000000000000,3'd1,"a<b other");
    chk(64'h3ff0000000000000,64'h3ff0000000000000,0,"equal");
    chk(64'h3ff8000000000000,64'h3ff0000000000000,0,"same exp a>b man");
    chk(64'h3ff0000000000000,64'h3ff8000000000000,0,"same exp a<b man");
    chk(64'hbff0000000000000,64'h3ff0000000000000,0,"neg a");
    chk(64'h3ff0000000000000,64'hbff0000000000000,0,"neg b");
    chk(64'h0000000000000000,64'h0000000000000000,0,"zeros");
    chk(64'h3ff0000000000000,64'h0000000000000000,0,"b zero");
    chk(64'h3ff0000000000000,64'h0000000000000001,0,"b denorm");
    chk(64'h0010000000000000,64'h000fffffffffffff,0,"norm-denorm");
    chk(64'h0000000000000005,64'h0000000000000003,0,"both denorm");
    chk(64'h7fe0000000000000,64'h0010000000000000,0,"huge shift");
    chk(64'h4000000000000001,64'h4000000000000000,0,"small diff");
    for (k=0;k<60;k=k+1) begin
      ra={$random,$random}; rb={$random,$random};
      if (k%2) rb[62:52]=ra[62:52]+(k%3);
      chk(ra,rb,k%8,"rand");
    end
    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
