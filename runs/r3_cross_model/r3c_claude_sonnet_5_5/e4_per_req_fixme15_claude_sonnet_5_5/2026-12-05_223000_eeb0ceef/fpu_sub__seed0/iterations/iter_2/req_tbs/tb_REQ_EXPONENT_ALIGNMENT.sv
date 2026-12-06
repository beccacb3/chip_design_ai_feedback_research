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

  initial begin
    #300000;
    $fatal(1, "FAIL: [REQ_EXPONENT_ALIGNMENT] timeout");
  end

  // Calibrated scale offset between model exponent and DUT exponent
  integer cal_c;
  reg     cal_done;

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

  // Check DUT against |A-B| (scale-invariant, offset calibrated on first case)
  task automatic check(input [63:0] a, input [63:0] b, input [127:0] name);
    integer ea, eb, el, es, d, k, sh1, sh2, e_m, e_d, delta;
    reg [127:0] ml, ms, diff, dn, dd;
    begin
      if ((^diff_2) === 1'bx || (^exponent_2) === 1'bx)
        $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] X on outputs %0s", name);
      ea=ee(a); eb=ee(b);
      if (a[62:0] >= b[62:0]) begin el=ea; es=eb; ml={64'b0,sig(a)}; ms={64'b0,sig(b)}; end
      else                    begin el=eb; es=ea; ml={64'b0,sig(b)}; ms={64'b0,sig(a)}; end
      d = el-es;
      diff = (ml<<d) - ms;
      if (diff==0) begin
        if (diff_2 !== 56'd0)
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] nonzero for equal operands %0s diff2=%h", name, diff_2);
      end else begin
        dn = {72'b0,diff_2};
        if (dn == 0)
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] zero diff_2 for nonzero difference %0s a=%h b=%h", name,a,b);
        sh1=0; dd=diff;
        for (k=0;k<128;k=k+1) if (!dd[127]) begin dd=dd<<1; sh1=sh1+1; end
        sh2=0;
        for (k=0;k<128;k=k+1) if (!dn[127]) begin dn=dn<<1; sh2=sh2+1; end
        // model: value = diff * 2^(es) ; exponent of normalized = es - sh1
        e_m = es - sh1;
        e_d = exponent_2;
        e_d = e_d - sh2;
        delta = e_m - e_d;
        if (dd !== dn)
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] mantissa mismatch %0s a=%h b=%h diff2=%h exp2=%0d",
                 name,a,b,diff_2,exponent_2);
        if (!cal_done) begin
          cal_c = delta; cal_done = 1;
        end else if (delta !== cal_c)
          $fatal(1,"FAIL: [REQ_EXPONENT_ALIGNMENT] exponent mismatch %0s a=%h b=%h diff2=%h exp2=%0d",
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
    cal_done = 0; cal_c = 0;
    opa=0; opb=0;
    repeat(3) @(negedge clk);
    rst=0;
    // equal exponents (first case calibrates the offset)
    run(mk(11'd1030,52'h8000000000000), mk(11'd1030,52'h4000000000000), "eq1");
    run(mk(11'd1023,52'hFFFFFFFFFFFFF), mk(11'd1023,52'h0000000000001), "eq2");
    run(mk(11'd500,52'h123456789ABCD), mk(11'd500,52'h123456789ABCC), "eq3");
    run(mk(11'd1030,52'h4000000000000), mk(11'd1030,52'h8000000000000), "eqswap");
    run(mk(11'd700,52'h5), mk(11'd700,52'h5), "eqsame");
    // normal exponent differences (exact within guard bits)
    for (i=1;i<=3;i=i+1) begin
      run(mk(11'd1030+i,52'hA5A5A5A5A5A58), mk(11'd1030,52'h5A5A5A5A5A5A0), "diff");
      run(mk(11'd300+i,52'h0), mk(11'd300,52'hFFFFFFFFFFFF8), "diff2");
      run(mk(11'd600,52'h5A5A5A5A5A5A0), mk(11'd600+i,52'hA5A5A5A5A5A58), "diffb");
    end
    run(mk(11'd400,52'h1000000000008), mk(11'd402,52'h2000000000000), "bgt");
    // large normal, small denormal (denormal effective exponent 1)
    run(mk(11'd2,52'hF000000000000), mk(11'd0,52'h4000000000000), "nd1");
    run(mk(11'd3,52'h8000000000010), mk(11'd0,52'h0000000000008), "nd3");
    run(mk(11'd4,52'h8000000000000), mk(11'd0,52'h0000000000008), "nd4");
    run(mk(11'd5,52'hC000000000000), mk(11'd0,52'h8000000000000), "nd5");
    run(mk(11'd0,52'h8), mk(11'd3,52'h8000000000010), "dn_b_large3");
    run(mk(11'd0,52'h8), mk(11'd4,52'h8000000000000), "dn_b_large4");
    $display("PASS: [REQ_EXPONENT_ALIGNMENT]");
    $finish;
  end
endmodule
