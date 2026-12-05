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

  // Watchdog
  initial begin
    #200000;
    $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] timeout");
  end

  function automatic [63:0] sig(input [63:0] x);
    reg [63:0] t;
    begin
      t = {12'b0, x[51:0]};
      if (x[62:52] != 0) t[52] = 1'b1;
      sig = t;
    end
  endfunction

  function automatic integer ee(input [63:0] x);
    ee = (x[62:52]==0) ? 1 : x[62:52];
  endfunction

  function automatic [63:0] mk(input [10:0] e, input [51:0] f);
    mk = {1'b0,e,f};
  endfunction

  // Compare DUT value with |A-B| by cross-normalization (bounded loops)
  task automatic check(input [63:0] a, input [63:0] b, input [127:0] name);
    integer ea, eb, el, es, d, k, sh1, sh2, e_exp, e_dut;
    reg [127:0] ml, ms, diff, dn, dd;
    reg a_ge;
    begin
      if (^diff_2 === 1'bx || ^exponent_2 === 1'bx)
        $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] X on outputs %0s", name);
      ea=ee(a); eb=ee(b);
      a_ge = (a[62:0] >= b[62:0]);
      if (a_ge) begin el=ea; es=eb; ml={64'b0,sig(a)}; ms={64'b0,sig(b)}; end
      else      begin el=eb; es=ea; ml={64'b0,sig(b)}; ms={64'b0,sig(a)}; end
      d = el-es;
      diff = (ml<<d) - ms;
      if (diff==0) begin
        if (diff_2 !== 56'd0)
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] nonzero for equal operands %0s diff2=%h", name, diff_2);
      end else begin
        dn = {72'b0,diff_2};
        e_dut = exponent_2 - 1078;
        e_exp = es - 1075;
        if (dn == 0)
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] zero diff_2 for nonzero difference %0s a=%h b=%h", name,a,b);
        sh1=0; dd=diff;
        for (k=0;k<128;k=k+1) if (!dd[127]) begin dd=dd<<1; sh1=sh1+1; end
        sh2=0;
        for (k=0;k<128;k=k+1) if (!dn[127]) begin dn=dn<<1; sh2=sh2+1; end
        if (dd !== dn || (e_exp-sh1) !== (e_dut-sh2))
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] value mismatch %0s a=%h b=%h diff2=%h exp2=%0d",
                 name,a,b,diff_2,exponent_2);
      end
    end
  endtask

  task automatic run(input [63:0] a, input [63:0] b, input [127:0] name);
    begin
      @(negedge clk); opa=a; opb=b; enable=1;
      repeat(8) @(negedge clk);
      check(a,b,name);
    end
  endtask

  integer i;
  initial begin
    opa=0; opb=0;
    repeat(3) @(negedge clk);
    rst=0;
    // equal exponents
    run(mk(11'd1030,52'h8000000000000), mk(11'd1030,52'h4000000000000), "eq1");
    run(mk(11'd1023,52'hFFFFFFFFFFFFF), mk(11'd1023,52'h0000000000001), "eq2");
    run(mk(11'd500,52'h123456789ABCD), mk(11'd500,52'h123456789ABCC), "eq3");
    run(mk(11'd700,52'h5), mk(11'd700,52'h5), "eqsame");
    // normal exponent differences (1..3, exact within guard bits)
    for (i=1;i<=3;i=i+1) begin
      run(mk(11'd1030+i,52'hA5A5A5A5A5A58), mk(11'd1030,52'h5A5A5A5A5A5A0), "diff");
      run(mk(11'd300+i,52'h0), mk(11'd300,52'hFFFFFFFFFFFF8), "diff2");
      run(mk(11'd600,52'h5A5A5A5A5A5A0), mk(11'd600+i,52'hA5A5A5A5A5A58), "diffb");
    end
    run(mk(11'd400,52'h1000000000008), mk(11'd402,52'h2000000000000), "bgt");
    // large normal, small denormal (effective exponent of denormal is 1)
    run(mk(11'd2,52'h8000000000000), mk(11'd0,52'h4000000000000), "nd1");
    run(mk(11'd3,52'h0000000000010), mk(11'd0,52'h0000000000008), "nd3");
    run(mk(11'd4,52'h0000000000000), mk(11'd0,52'h0000000000008), "nd4");
    run(mk(11'd0,52'h8), mk(11'd2,52'h8000000000000), "dn_b_large");
    run(mk(11'd0,52'h8), mk(11'd3,52'h0000000000010), "dn_b_large3");
    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule
