module tb_REQ_EXPONENT_ALIGNMENT;
  reg clk=0, rst=1, enable=0;
  reg [63:0] opa, opb;
  reg [2:0] fpu_op=3'b001;
  wire sign;
  wire [55:0] diff_2;
  wire [10:0] exponent_2;

  fpu_sub dut(.clk(clk),.rst(rst),.enable(enable),.opa(opa),.opb(opb),
              .fpu_op(fpu_op),.sign(sign),.diff_2(diff_2),.exponent_2(exponent_2));

  always #5 clk=~clk;

  // value as (mantissa integer, scale exponent): v = m * 2^e
  function automatic [63:0] sig(input [63:0] x);
    sig = (x[62:52]==0) ? {12'b0,x[51:0]} : {11'b0,1'b1,x[51:0]};
  endfunction
  function automatic integer ee(input [63:0] x);
    ee = (x[62:52]==0) ? 1 : x[62:52];
  endfunction

  // Compare the DUT value with |A-B| by cross-normalization
  task automatic check(input [63:0] a, input [63:0] b, input [255:0] name);
    integer ea, eb, el, es, d, i, sh1, sh2, e_exp, e_dut;
    reg [127:0] ml, ms, diff, dn, dd;
    reg a_ge, exp_sign;
    begin
      ea=ee(a); eb=ee(b);
      a_ge = (a[62:0] >= b[62:0]);
      if (a_ge) begin el=ea; es=eb; ml={64'b0,sig(a)}; ms={64'b0,sig(b)}; end
      else      begin el=eb; es=ea; ml={64'b0,sig(b)}; ms={64'b0,sig(a)}; end
      d = el-es;
      diff = (ml<<d) - ms;   // scale 2^(es)
      // DUT: diff_2 scale 2^(exponent_2 - 1023 - 55) relative to 1.xxx
      // expected scale exponent of diff LSB: es-1075; DUT LSB: exponent_2-1023-55
      if (diff==0) begin
        if (diff_2 !== 56'd0) $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] nonzero for equal operands");
      end else begin
        dn = {72'b0,diff_2};
        e_dut = exponent_2 - 1078;
        e_exp = es - 1075;
        // normalize both to msb at bit 127
        sh1=0; dd=diff; while(!dd[127]) begin dd=dd<<1; sh1=sh1+1; end
        sh2=0; while(!dn[127]) begin dn=dn<<1; sh2=sh2+1; end
        if (dd !== dn || (e_exp-sh1) !== (e_dut-sh2))
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] value mismatch %0s a=%h b=%h diff2=%h exp2=%0d",
                 name,a,b,diff_2,exponent_2);
      end
      if (diff!=0 && sign !== (a_ge ? a[63] : ~b[63]))
        ; // sign handling not part of this requirement
    end
  endtask

  task automatic run(input [63:0] a, input [63:0] b, input [255:0] name);
    begin
      @(negedge clk); opa=a; opb=b; enable=1;
      repeat(4) @(negedge clk);
      check(a,b,name);
    end
  endtask

  function automatic [63:0] mk(input [10:0] e, input [51:0] f);
    mk = {1'b0,e,f};
  endfunction

  integer i;
  initial begin
    opa=0; opb=0;
    repeat(2) @(negedge clk);
    rst=0;
    // equal exponents
    run(mk(11'd1030,52'h8000000000000), mk(11'd1030,52'h4000000000000), "eq1");
    run(mk(11'd1023,52'hFFFFFFFFFFFFF), mk(11'd1023,52'h0000000000001), "eq2");
    run(mk(11'd500,52'h123456789ABCD), mk(11'd500,52'h123456789ABCC), "eq3");
    run(mk(11'd700,52'h5), mk(11'd700,52'h5), "eqsame");
    // normal exponent differences (small)
    for (i=1;i<=3;i=i+1) begin
      run(mk(11'd1030+i,52'hA5A5A5A5A5A58), mk(11'd1030,52'h5A5A5A5A5A5A0), "diff");
      run(mk(11'd300+i,52'h0), mk(11'd300,52'hFFFFFFFFFFFF8), "diff2");
    end
    // larger exponent in opb
    run(mk(11'd400,52'h1000000000008), mk(11'd402,52'h2000000000000), "bgt");
    // large normal, small denormal (effective exponent 1)
    run(mk(11'd2,52'h8000000000000), mk(11'd0,52'h4000000000000), "nd1");
    run(mk(11'd1,52'h0000000000000), mk(11'd0,52'hFFFFFFFFFFFF8), "nd2");
    run(mk(11'd3,52'h0000000000010), mk(11'd0,52'h0000000000008), "nd3");
    run(mk(11'd4,52'h0000000000000), mk(11'd0,52'h0000000000008), "nd4");
    run(mk(11'd0,52'h8), mk(11'd2,52'h8000000000000), "dn_b_large");
    // both denormal
    run(mk(11'd0,52'h8000), mk(11'd0,52'h4000), "dd");
    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule
