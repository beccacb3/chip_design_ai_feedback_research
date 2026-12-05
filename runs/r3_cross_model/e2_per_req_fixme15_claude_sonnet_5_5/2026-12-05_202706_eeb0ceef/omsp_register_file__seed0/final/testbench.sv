`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
  reg mclk=0, puc=0, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=16'h1234, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;
  integer i;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc), .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr), .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task clk; begin @(posedge mclk); #1; end endtask

  task idle; begin
    reg_dest_wr=0; reg_sp_wr=0; reg_sr_wr=0; reg_sr_clr=0; reg_incr=0;
    alu_stat_wr=0; inst_dest=0; inst_src=0; reg_pc_call=0; inst_bw=0;
  end endtask

  task fill; integer k; begin
    idle;
    for (k=3;k<16;k=k+1) begin
      inst_dest = 16'h1<<k; reg_dest_val = 16'hA5A5 ^ (k*16'h0101 + 16'h1111);
      reg_dest_wr=1; clk; reg_dest_wr=0;
    end
    reg_sp_val=16'h7FF1; reg_sp_wr=1; clk; reg_sp_wr=0;
    inst_dest=16'h0004; reg_dest_val=16'hFFFF; reg_dest_wr=1; reg_sr_wr=1; clk;
    idle;
    alu_stat=4'hF; alu_stat_wr=4'hF; clk; idle;
  end endtask

  task check_zero; integer k; begin
    idle;
    #1;
    if (status!==4'h0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] status not zero"); end
    if (cpuoff!==1'b0 || gie!==1'b0 || oscoff!==1'b0 || scg1!==1'b0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] control bits not zero"); end
    for (k=1;k<16;k=k+1) begin
      inst_src = 16'h1<<k; inst_dest = 16'h1<<k; #1;
      if (k!=1 || 1) begin
        if (reg_src!==16'h0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] reg_src R%0d nonzero %h", k, reg_src); end
        if (reg_dest!==16'h0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] reg_dest R%0d nonzero %h", k, reg_dest); end
      end
    end
    idle;
  end endtask

  // Apply puc for n clocks with given write controls held, then drop all and release
  task do_reset(input integer n); integer k; begin
    puc=1;
    for (k=0;k<n;k=k+1) clk;
    check_zero;          // while puc still high (idle applied inside)
    puc=0;
    clk;                 // idle clock after release
    check_zero;
    clk; clk;
    check_zero;
  end endtask

  initial begin
    idle;
    puc=1; clk; clk; puc=0; clk;

    // setup sanity
    fill;
    inst_src=16'h0008; #1;
    if (reg_src===16'h0) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] setup write failed"); end
    idle; #1;
    if (!(cpuoff===1'b1 && gie===1'b1 && oscoff===1'b1 && scg1===1'b1)) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] setup SR write failed"); end
    if (status!==4'hF) begin if (!__req_done) $fatal(1,"FAIL: [REQ_RESET] setup status failed"); end

    // scenario 1: puc asserted
    do_reset(2);

    // puc asserted again from fill state
    fill;
    do_reset(1);

    // scenario 2: puc with dest write (writes asserted during puc)
    fill;
    inst_dest=16'h0100; reg_dest_val=16'hBEEF; reg_dest_wr=1;
    puc=1; clk; clk;
    check_zero;
    puc=0; clk; check_zero; clk; check_zero;

    for (i=3;i<16;i=i+1) begin
      fill;
      inst_dest=16'h1<<i; reg_dest_val=16'hFFFF; reg_dest_wr=1; reg_sp_val=16'h1111; reg_sp_wr=1;
      puc=1; clk; clk;
      check_zero;
      puc=0; clk; check_zero;
    end

    // scenario 3: puc with SR write
    fill;
    inst_dest=16'h0004; reg_dest_val=16'hFFFF; reg_dest_wr=1; reg_sr_wr=1;
    alu_stat=4'hF; alu_stat_wr=4'hF;
    puc=1; clk; clk;
    check_zero;
    puc=0; clk; check_zero; clk; check_zero;

    // puc with alu status write only
    fill;
    alu_stat=4'hF; alu_stat_wr=4'hF;
    puc=1; clk; clk;
    check_zero;
    puc=0; clk; check_zero;

    clk; clk; check_zero;

    $display("PASS: [REQ_RESET]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut (
    .cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw), .pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i;

  function [15:0] calc(input integer r, input bw, input [15:0] v);
    reg [15:0] t;
    begin
      t = bw ? {8'h00, v[7:0]} : v;
      if (r == 1) t[0] = 1'b0;
      calc = t;
    end
  endfunction

  task check(input integer r, input [15:0] e, input [255:0] what);
    begin
      inst_src = 16'h1 << r;
      inst_dest = 16'h1 << r;
      #1;
      if (reg_src !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_src r%0d got %h exp %h", r, reg_src, e); end
      if (reg_dest !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] reg_dest r%0d got %h exp %h", r, reg_dest, e); end
    end
  endtask

  task wr(input integer r, input bw, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw = bw; inst_dest = 16'h1 << r; inst_src = 16'h1 << r;
      reg_dest_val = v; reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0;
      exp[r] = calc(r, bw, v);
      check(r, exp[r], "w");
    end
  endtask

  task wr_nowe(input integer r, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw = 0; inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 0;
      @(negedge mclk);
      check(r, exp[r], "nowe");
    end
  endtask

  integer r;
  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
    pc = 16'h0; reg_dest_val = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_val = 0;
    reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    for (i = 0; i < 16; i = i + 1) exp[i] = 0;
    for (r = 3; r < 16; r = r + 1) begin
      check(r, 16'h0, "rst");
    end
    check(1, 16'h0, "rst");

    for (r = 1; r < 16; r = r + 1) begin
      if (r != 2) begin
        wr(r, 0, 16'hA5C3 ^ (r * 16'h1111));
        wr(r, 1, 16'h5A96 ^ (r * 16'h0101));
      end
    end
    // byte write with nonzero upper byte over a word-filled register
    wr(3, 0, 16'hFFFF);
    wr(3, 1, 16'hFF12);
    wr(3, 1, 16'h1234);
    // odd stack pointer
    wr(1, 0, 16'h1235);
    wr(1, 0, 16'hFFFF);
    wr(1, 1, 16'hABF7);
    wr(1, 1, 16'h0001);
    wr(1, 0, 16'h8001);
    // no write enable: values unchanged
    for (r = 1; r < 16; r = r + 1)
      if (r != 2) wr_nowe(r, 16'hDEAD);
    // final verification that no register was disturbed
    for (r = 1; r < 16; r = r + 1)
      if (r != 2) check(r, exp[r], "final");

    $display("PASS: [REQ_DEST_REGISTER_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 16'h0002, pc = 0, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1),
    .status(status), .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task idle;
    begin
      reg_dest_wr = 0; reg_sp_wr = 0; reg_incr = 0; inst_dest = 0; inst_src = 16'h0002;
    end
  endtask

  // Stimulus is applied at negedge; exactly one posedge is consumed here.
  task step;
    begin
      @(posedge mclk);
      #1;
    end
  endtask

  task chk(input [15:0] exp, input [255:0] what);
    begin
      idle;
      #1;
      if (reg_src !== exp) begin
        $display("%0s: got %h exp %h", what, reg_src, exp);
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] r1 mismatch"); end
      end
    end
  endtask

  integer i;
  reg [15:0] v;

  initial begin
    @(negedge mclk);
    @(negedge mclk);
    puc = 0;
    // sp write active
    @(negedge mclk);
    reg_sp_val = 16'h1234; reg_sp_wr = 1;
    step; chk(16'h1234, "sp_write");
    // odd value
    @(negedge mclk);
    reg_sp_val = 16'h5679; reg_sp_wr = 1;
    step; chk(16'h5678, "sp_odd");
    // no write without enable
    @(negedge mclk);
    idle; reg_sp_val = 16'hAAAA;
    step; chk(16'h5678, "no_wr");
    // several odd/even values
    for (i = 0; i < 8; i = i + 1) begin
      v = 16'h0101 * (i + 1) + 16'h0F03 * i + 1;
      @(negedge mclk);
      reg_sp_val = v; reg_sp_wr = 1;
      step; chk(v & 16'hFFFE, "sp_loop");
    end
    // sp write with increment: sp write wins
    for (i = 0; i < 2; i = i + 1) begin
      @(negedge mclk);
      inst_bw = i; reg_sp_val = 16'h2001; reg_sp_wr = 1;
      inst_src = 16'h0002; reg_incr = 1;
      step; chk(16'h2000, "sp_with_incr");
    end
    // increment alone (word)
    @(negedge mclk);
    inst_bw = 0; reg_sp_wr = 0; inst_src = 16'h0002; reg_incr = 1;
    step; chk(16'h2002, "incr_alone");
    // destination write priority
    @(negedge mclk);
    inst_bw = 0; inst_dest = 16'h0002; reg_dest_wr = 1; reg_dest_val = 16'h4440;
    reg_sp_val = 16'h7770; reg_sp_wr = 1; reg_incr = 0; inst_src = 16'h0002;
    step; chk(16'h4440, "dest_priority");
    // dest priority with incr too
    @(negedge mclk);
    inst_dest = 16'h0002; reg_dest_wr = 1; reg_dest_val = 16'h3330;
    reg_sp_val = 16'h6660; reg_sp_wr = 1; reg_incr = 1; inst_src = 16'h0002;
    step; chk(16'h3330, "dest_priority_incr");
    // dest write to other register does not block sp write
    @(negedge mclk);
    inst_dest = 16'h0010; reg_dest_wr = 1; reg_dest_val = 16'h1110;
    reg_sp_val = 16'h8880; reg_sp_wr = 1; reg_incr = 0;
    step; chk(16'h8880, "other_dest");
    // reset priority
    @(negedge mclk);
    idle; reg_sp_val = 16'h9990; reg_sp_wr = 1; puc = 1;
    step; chk(16'h0000, "reset");
    puc = 0;
    $display("PASS: [REQ_STACK_POINTER_WRITE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_REGISTER_INCREMENT =====
module tb_REQ_REGISTER_INCREMENT;
    reg __req_done = 1'b0;
  reg mclk=0, puc=1, inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task load(input integer r, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw=0; inst_dest=16'h1<<r; reg_dest_val=v; reg_dest_wr=1;
      @(negedge mclk);
      reg_dest_wr=0; inst_dest=0;
    end
  endtask

  task rd(input integer r, output [15:0] v);
    begin
      inst_src=16'h1<<r; reg_incr=0; reg_sr_clr=0;
      #1; v=reg_src;
    end
  endtask

  task incr(input integer r, input bw);
    begin
      @(negedge mclk);
      inst_bw=bw; inst_src=16'h1<<r; reg_incr=1;
      @(negedge mclk);
      reg_incr=0;
    end
  endtask

  task test(input integer r, input bw, input [15:0] init);
    reg [15:0] exp, got, st;
    begin
      load(r, init);
      rd(r, st);
      exp = st + (bw ? 16'd1 : 16'd2);
      if (r==1) exp = exp & 16'hFFFE;
      incr(r, bw);
      rd(r, got);
      if (got !== exp)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r%0d bw=%0d init=%h start=%h exp=%h got=%h", r, bw, init, st, exp, got); end
    end
  endtask

  integer r, k;
  reg [15:0] a, b, c;
  reg [15:0] vals [0:2];

  initial begin
    vals[0]=16'h0100; vals[1]=16'h1233; vals[2]=16'hFFFE;
    @(negedge mclk); @(negedge mclk); puc=0;
    for (r=1; r<16; r=r+1) begin
      if (r!=2) begin
        for (k=0; k<3; k=k+1) begin
          test(r, 0, vals[k]);
          test(r, 1, vals[k]);
        end
        // wraparound
        test(r, 0, 16'hFFFE);
        test(r, 1, 16'hFFFF);
        test(r, 0, 16'hFFFF);
      end
    end
    // sr_clr: increment targets r2 (inst_src_in=4), not inst_src
    load(5, 16'h0200);
    load(6, 16'h0300);
    rd(5, a);
    @(negedge mclk);
    inst_bw=0; inst_src=16'h1<<5; reg_incr=1; reg_sr_clr=1;
    @(negedge mclk);
    reg_incr=0; reg_sr_clr=0;
    rd(5, b);
    if (b !== a)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r5 incremented despite reg_sr_clr"); end
    rd(6, c);
    if (c !== 16'h0300)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] r6 changed unexpectedly"); end
    $display("PASS: [REQ_REGISTER_INCREMENT]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATUS_REGISTER_UPDATE =====
module tb_REQ_STATUS_REGISTER_UPDATE;
    reg __req_done = 1'b0;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=16'h1000, reg_dest_val=0, reg_sp_val=0;
  reg reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),.reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),
    .status(status),.alu_stat(alu_stat),.alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),
    .inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),.pc(pc),.puc(puc),
    .reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg c, z, n, v;
  reg [7:3] hi;

  task check;
    begin
      if (status !== {v,n,z,c}) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] status %b exp %b", status, {v,n,z,c}); end
      if (gie !== hi[3]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] gie"); end
      if (cpuoff !== hi[4]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] cpuoff"); end
      if (oscoff !== hi[5]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] oscoff"); end
      if (scg1 !== hi[7]) begin if (!__req_done) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] scg1"); end
    end
  endtask

  // one cycle: drive, clock, update model, check
  task cyc(input clr, input srw, input [15:0] val, input [3:0] as, input [3:0] aw);
    begin
      @(negedge mclk);
      reg_sr_clr = clr; reg_sr_wr = srw; reg_dest_val = val;
      alu_stat = as; alu_stat_wr = aw;
      @(negedge mclk);
      if (clr) begin c=0; z=0; n=0; v=0; hi=0; end
      else begin
        if (aw[0]) c = as[0]; else if (srw) c = val[0];
        if (aw[1]) z = as[1]; else if (srw) z = val[1];
        if (aw[2]) n = as[2]; else if (srw) n = val[2];
        if (aw[3]) v = as[3]; else if (srw) v = val[8];
        if (srw) hi = val[7:3];
      end
      check;
    end
  endtask

  integer i, k;
  reg [15:0] rv;
  reg rc, rs;
  reg [3:0] ra, rw;
  initial begin
    repeat (2) @(negedge mclk);
    puc = 0;
    c=0; z=0; n=0; v=0; hi=0;
    @(negedge mclk);
    check;
    // sr_clear_active: write ones then clear (clear alone, stale alu data present)
    cyc(0,1,16'hFFFF,0,0);
    cyc(1,0,16'h0000,4'hF,0);
    cyc(0,1,16'hFFFF,0,0);
    cyc(1,0,16'hFFFF,4'hF,0);
    // sr_write_update
    cyc(0,1,16'h0155,0,0);
    cyc(0,1,16'h00A8,0,0);
    cyc(0,1,16'h0007,0,0);
    cyc(0,1,16'h01FF,0,0);
    // retain
    cyc(0,0,16'hFFFF,4'hF,0);
    cyc(0,0,16'h0000,4'h0,0);
    // per-flag alu write 0/1, and alu priority over sr write
    for (i=0;i<4;i=i+1) begin
      cyc(0,0,0,4'hF,4'h0);
      cyc(0,0,0,4'h0,4'h1<<i);
      cyc(0,0,0,4'hF,4'h1<<i);
      cyc(0,0,0,4'h0,4'h1<<i);
      cyc(0,1,16'hFFFF,4'h0,4'h1<<i);
      cyc(0,1,16'h0000,4'hF,4'h1<<i);
    end
    // random mix; clear never overlaps with writes
    for (k=0;k<300;k=k+1) begin
      rv = $random;
      rc = (($random & 7)==0);
      rs = $random;
      ra = $random;
      rw = $random;
      if (rc) begin rs = 0; rw = 0; end
      cyc(rc, rs, rv, ra, rw);
    end
    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_STATUS_OUTPUTS =====
module tb_REQ_STATUS_OUTPUTS;
    reg __req_done = 1'b0;
  reg mclk=0, puc=1;
  reg [3:0] alu_stat=0, alu_stat_wr=0;
  reg inst_bw=0, reg_dest_wr=0, reg_pc_call=0, reg_sp_wr=0, reg_sr_wr=0, reg_sr_clr=0, reg_incr=0;
  reg [15:0] inst_dest=0, inst_src=0, pc=0, reg_dest_val=0, reg_sp_val=0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff),.gie(gie),.oscoff(oscoff),.pc_sw(pc_sw),.pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),.reg_src(reg_src),.scg1(scg1),.status(status),.alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),.inst_bw(inst_bw),.inst_dest(inst_dest),.inst_src(inst_src),.mclk(mclk),
    .pc(pc),.puc(puc),.reg_dest_val(reg_dest_val),.reg_dest_wr(reg_dest_wr),.reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),.reg_sp_wr(reg_sp_wr),.reg_sr_wr(reg_sr_wr),.reg_sr_clr(reg_sr_clr),.reg_incr(reg_incr));

  always #5 mclk=~mclk;

  reg [15:0] exp_sr;   // expected SR (known after first write)

  task chk(input [15:0] v);
    begin
      if (gie !== v[3]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] gie mismatch val=%h",v); end
      if (oscoff !== v[5]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] oscoff mismatch val=%h",v); end
      if (scg1 !== v[7]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] scg1 mismatch val=%h",v); end
      if (cpuoff !== v[4]) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff mismatch val=%h",v); end
      if (status !== {v[8],v[2],v[1],v[0]}) begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] status mismatch val=%h got %h",v,status); end
    end
  endtask

  // mode 0: reg_dest_wr with inst_dest[2]; mode 1: reg_sr_wr
  task wr_sr(input [15:0] v, input mode);
    begin
      @(negedge mclk);
      alu_stat_wr=0; inst_bw=0; reg_dest_val=v;
      if (mode) begin reg_sr_wr=1; inst_dest=0; reg_dest_wr=0; end
      else begin reg_sr_wr=0; inst_dest=16'h0004; reg_dest_wr=1; end
      #1;
      // immediate cpuoff: set must show at once; 0->0 must stay 0
      if (v[4] && cpuoff !== 1'b1)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate set mismatch val=%h",v); end
      if (!v[4] && !exp_sr[4] && cpuoff !== 1'b0)
        begin if (!__req_done) $fatal(1,"FAIL: [REQ_STATUS_OUTPUTS] cpuoff immediate stay-clear mismatch val=%h",v); end
      @(posedge mclk); #1;
      exp_sr = v;
      chk(exp_sr);
      @(negedge mclk);
      reg_dest_wr=0; reg_sr_wr=0; inst_dest=0;
    end
  endtask

  integer i, k;
  reg [15:0] pats [0:5];
  initial begin
    exp_sr = 16'h0000;
    @(negedge mclk); @(negedge mclk);
    puc=0;
    for (k=0;k<2;k=k+1) begin
      wr_sr(16'h0000,k);
      wr_sr(16'h0008,k); wr_sr(16'h0000,k);
      wr_sr(16'h0010,k); wr_sr(16'h0000,k);
      wr_sr(16'h0020,k); wr_sr(16'h0000,k);
      wr_sr(16'h0080,k); wr_sr(16'h0000,k);
      wr_sr(16'h0001,k); wr_sr(16'h0002,k); wr_sr(16'h0004,k); wr_sr(16'h0100,k);
      wr_sr(16'h0000,k);
      wr_sr(16'h01BF,k);
      wr_sr(16'h01B7,k); wr_sr(16'h01A7,k); wr_sr(16'h0127,k); wr_sr(16'h0027,k);
      pats[0]=16'h0038; pats[1]=16'h0098; pats[2]=16'h00A8; pats[3]=16'h0107; pats[4]=16'h0090; pats[5]=16'h0000;
      for (i=0;i<6;i=i+1) wr_sr(pats[i],k);
      wr_sr(16'h00B8,k);
      @(negedge mclk); @(negedge mclk);
      chk(exp_sr);
    end
    $display("PASS: [REQ_STATUS_OUTPUTS]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_SOURCE_READ =====
module tb_REQ_SOURCE_READ;
    reg __req_done = 1'b0;
  reg mclk = 0;
  reg puc;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1),
    .status(status), .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i;
  reg [15:0] v;

  task idle;
    begin
      alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
      reg_dest_val = 0; reg_dest_wr = 0; reg_pc_call = 0; reg_sp_val = 0;
      reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    end
  endtask

  task wr(input integer n, input [15:0] val);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n;
      reg_dest_val = val;
      reg_dest_wr = 1;
      if (n == 2) reg_sr_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0; reg_sr_wr = 0; inst_dest = 0;
    end
  endtask

  // Read at a negedge, check shortly after
  task rd(input integer n, input [15:0] e);
    begin
      @(negedge mclk);
      inst_src = 16'h1 << n;
      #1;
      if (reg_src !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] r%0d read %h expected %h", n, reg_src, e); end
    end
  endtask

  // Read with sr_clr asserted; deasserted within the same phase
  task rd_clr(input integer n, input [15:0] e);
    begin
      @(negedge mclk);
      inst_src = 16'h1 << n;
      reg_sr_clr = 1;
      #1;
      if (reg_src !== e)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] sr_clr with src r%0d gave %h expected %h", n, reg_src, e); end
      reg_sr_clr = 0;
    end
  endtask

  initial begin
    idle; pc = 16'h0000; puc = 1;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);

    // read_r0: follows pc
    for (i = 0; i < 4; i = i + 1) begin
      case (i)
        0: pc = 16'h1234;
        1: pc = 16'hFFFE;
        2: pc = 16'h0000;
        default: pc = 16'hA5A6;
      endcase
      rd(0, pc);
    end

    // write and read r1, r3..r15
    for (i = 1; i < 16; i = i + 1) begin
      if (i != 2) begin
        exp[i] = 16'h1111 * i + 16'h0100 + i;
        if (i == 1) exp[i] = exp[i] & 16'hFFFE;
        wr(i, exp[i]);
        rd(i, exp[i]);
      end
    end

    // re-read all for aliasing
    pc = 16'h4321;
    for (i = 1; i < 16; i = i + 1)
      if (i != 2) rd(i, exp[i]);
    rd(0, 16'h4321);

    // read_r2: write SR, read back
    wr(2, 16'h0008);
    rd(2, 16'h0008);
    wr(2, 16'h0108);
    rd(2, 16'h0108);
    wr(2, 16'h0008);
    rd(2, 16'h0008);

    // read_with_sr_clr: forces r2 regardless of inst_src
    // Each check is within one phase; SR rewritten before each
    for (i = 0; i < 16; i = i + 1) begin
      wr(2, 16'h0008);
      rd_clr(i, 16'h0008);
      // sr_clr released before posedge; r2 unchanged
      @(negedge mclk);
      idle;
    end

    // Non-r2 regs still read normally after clr phases
    for (i = 3; i < 16; i = i + 1) rd(i, exp[i]);

    // sr_clr with inst_src zero still selects r2
    wr(2, 16'h0008);
    @(negedge mclk);
    inst_src = 16'h0000;
    reg_sr_clr = 1;
    #1;
    if (reg_src !== 16'h0008)
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_SOURCE_READ] sr_clr with src none gave %h expected 0008", reg_src); end
    reg_sr_clr = 0;
    @(negedge mclk);
    idle;

    $display("PASS: [REQ_SOURCE_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_DESTINATION_READ =====
module tb_REQ_DESTINATION_READ;
    reg __req_done = 1'b0;
  reg mclk = 0, puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 0, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(.cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1),
    .status(status), .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i;

  function [15:0] pat(input integer n);
    pat = (16'h1111 * n) ^ 16'hA5C3 ^ (n << 4);
  endfunction

  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_dest = 16'h1 << n; reg_dest_val = v; reg_dest_wr = 1;
      @(negedge mclk);
      reg_dest_wr = 0; inst_dest = 0;
    end
  endtask

  task rd(input integer n, input [15:0] e, input [15:0] mask);
    begin
      inst_dest = 16'h1 << n;
      #1;
      if ((reg_dest & mask) !== (e & mask))
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h expected %h", n, reg_dest, e); end
    end
  endtask

  initial begin
    repeat (2) @(negedge mclk);
    puc = 0;
    // r0 follows pc
    for (i = 0; i < 4; i = i + 1) begin
      pc = pat(i + 40);
      rd(0, pc, 16'hFFFF);
    end
    // write r1, r3..r15
    for (i = 1; i < 16; i = i + 1) begin
      if (i != 2) begin
        exp[i] = pat(i);
        wr(i, exp[i]);
      end
    end
    // r2 with partial mask
    wr(2, 16'h0101);
    exp[2] = 16'h0101;
    pc = 16'h3C3C;
    exp[0] = pc;
    // read all, checking for aliasing
    for (i = 0; i < 16; i = i + 1) begin
      if (i == 2) rd(i, exp[i], 16'h0101);
      else rd(i, exp[i], 16'hFFFF);
    end
    // second pass with different pc and reversed order
    pc = 16'hFFFF; exp[0] = pc;
    for (i = 15; i >= 0; i = i - 1) begin
      if (i == 2) rd(i, exp[i], 16'h0101);
      else rd(i, exp[i], 16'hFFFF);
    end
    $display("PASS: [REQ_DESTINATION_READ]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
  reg [3:0] alu_stat, alu_stat_wr;
  reg inst_bw;
  reg [15:0] inst_dest, inst_src, pc, reg_dest_val, reg_sp_val;
  reg mclk, puc, reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
  wire cpuoff, gie, oscoff, scg1, pc_sw_wr;
  wire [15:0] pc_sw, reg_dest, reg_src;
  wire [3:0] status;

  omsp_register_file dut(
    .cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw), .pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest), .reg_src(reg_src), .scg1(scg1), .status(status),
    .alu_stat(alu_stat), .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw),
    .inst_dest(inst_dest), .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr), .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val), .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  task check(input [15:0] d, input bw, input [15:0] dst, input wr, input call);
    reg [15:0] ev;
    reg ew;
    begin
      inst_dest = dst; inst_bw = bw; reg_dest_val = d;
      reg_dest_wr = wr; reg_pc_call = call;
      #2;
      ev = bw ? {8'h00, d[7:0]} : d;
      ew = (dst[0] & wr) | call;
      if (pc_sw !== ev)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw=%h exp=%h (bw=%b dst=%h wr=%b call=%b)", pc_sw, ev, bw, dst, wr, call); end
      if (pc_sw_wr !== ew)
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr=%b exp=%b (bw=%b dst=%h wr=%b call=%b)", pc_sw_wr, ew, bw, dst, wr, call); end
      #3;
    end
  endtask

  integer i;
  reg [15:0] rd;
  initial begin
    mclk = 0; puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0;
    inst_dest = 0; inst_src = 0; pc = 16'h1234; reg_dest_val = 0; reg_sp_val = 0;
    reg_dest_wr = 0; reg_pc_call = 0; reg_sp_wr = 0; reg_sr_wr = 0;
    reg_sr_clr = 0; reg_incr = 0;
    #12 puc = 0;
    #10;
    // pc write word / byte
    check(16'hABCD, 0, 16'h0001, 1, 0);
    check(16'hABCD, 1, 16'h0001, 1, 0);
    check(16'hFFFF, 1, 16'h0001, 1, 0);
    check(16'h00FF, 0, 16'h0001, 1, 0);
    // call
    check(16'h5678, 0, 16'h0002, 0, 1);
    check(16'h5678, 1, 16'h0000, 0, 1);
    check(16'h9ABC, 0, 16'h0001, 1, 1);
    // no write
    check(16'h1111, 0, 16'h0001, 0, 0);
    check(16'h1111, 1, 16'h0000, 1, 0);
    // non-PC dest with write
    check(16'h2222, 0, 16'h0002, 1, 0);
    check(16'h2222, 1, 16'h8000, 1, 0);
    check(16'h2222, 0, 16'h0004, 1, 0);
    // dest bit 0 plus others
    check(16'h3333, 0, 16'h0003, 1, 0);
    // sweep dest one-hot
    for (i = 0; i < 16; i = i + 1) begin
      check(16'hA55A, 0, 16'h1 << i, 1, 0);
      check(16'hA55A, 1, 16'h1 << i, 1, 0);
      check(16'hA55A, 1, 16'h1 << i, 0, 1);
    end
    // random
    for (i = 0; i < 300; i = i + 1) begin
      rd = $random;
      check($random, $random, rd, $random, $random);
    end
    $display("PASS: [REQ_PC_SWITCH]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_REGISTER_INCREMENT u_REQ_REGISTER_INCREMENT();
    tb_REQ_STATUS_REGISTER_UPDATE u_REQ_STATUS_REGISTER_UPDATE();
    tb_REQ_STATUS_OUTPUTS u_REQ_STATUS_OUTPUTS();
    tb_REQ_SOURCE_READ u_REQ_SOURCE_READ();
    tb_REQ_DESTINATION_READ u_REQ_DESTINATION_READ();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_REGISTER_INCREMENT.__req_done && u_REQ_STATUS_REGISTER_UPDATE.__req_done && u_REQ_STATUS_OUTPUTS.__req_done && u_REQ_SOURCE_READ.__req_done && u_REQ_DESTINATION_READ.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
