`timescale 1ns/1ps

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
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_REGISTER_INCREMENT u_REQ_REGISTER_INCREMENT();
    tb_REQ_DESTINATION_READ u_REQ_DESTINATION_READ();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_REGISTER_INCREMENT.__req_done && u_REQ_DESTINATION_READ.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
