`timescale 1ns/1ps
module tb;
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

  task fail(input [255:0] msg);
    $fatal(1, "FAIL: %0s", msg);
  endtask

  task idle;
    begin
      alu_stat_wr = 0; alu_stat = 0; inst_bw = 0; inst_dest = 0; inst_src = 0;
      reg_dest_wr = 0; reg_pc_call = 0; reg_sp_wr = 0; reg_sr_wr = 0;
      reg_sr_clr = 0; reg_incr = 0;
    end
  endtask

  task step;
    begin @(posedge mclk); #1; end
  endtask

  task chk_sr;
    reg [15:0] e;
    begin
      e = exp[2];
      if (status !== {e[8], e[2], e[1], e[0]}) fail("status");
      if (gie !== e[3]) fail("gie");
      if (cpuoff !== e[4]) fail("cpuoff");
      if (oscoff !== e[5]) fail("oscoff");
      if (scg1 !== e[7]) fail("scg1");
    end
  endtask

  // read register r via src and dest ports and compare
  task rd(input integer r);
    begin
      inst_src = 16'h1 << r; inst_dest = 16'h1 << r; #1;
      if (reg_src !== exp[r]) fail("reg_src mismatch");
      if (reg_dest !== exp[r]) fail("reg_dest mismatch");
      inst_src = 0; inst_dest = 0;
    end
  endtask

  task rd_all;
    integer k;
    begin
      for (k = 2; k < 16; k = k + 1) if (k != 3 || 1) rd(k);
      chk_sr;
    end
  endtask

  task wr(input integer r, input [15:0] v, input bw);
    reg [15:0] vi;
    begin
      vi = bw ? {8'h00, v[7:0]} : v;
      inst_dest = 16'h1 << r; reg_dest_val = v; inst_bw = bw; reg_dest_wr = 1;
      step;
      reg_dest_wr = 0; inst_dest = 0; inst_bw = 0;
      if (r == 2) exp[2] = vi & 16'h01FF; else exp[r] = vi;
    end
  endtask

  task inc(input integer r, input bw);
    begin
      inst_src = 16'h1 << r; inst_bw = bw; reg_incr = 1;
      step;
      reg_incr = 0; inst_src = 0; inst_bw = 0;
      exp[r] = exp[r] + (bw ? 16'd1 : 16'd2);
    end
  endtask

  initial begin
    idle; puc = 1; pc = 16'h1234; reg_dest_val = 0; reg_sp_val = 0;
    step; step;
    puc = 0;
    for (i = 0; i < 16; i = i + 1) exp[i] = 0;
    rd_all;
    // r0 reads pc
    pc = 16'hBEEE; inst_src = 1; inst_dest = 1; #1;
    if (reg_src !== pc || reg_dest !== pc) fail("r0 read pc");
    inst_src = 0; inst_dest = 0;

    // word writes to each GPR
    for (i = 4; i < 16; i = i + 1) wr(i, 16'hA500 + i*16'h0111, 0);
    rd_all;
    // byte writes
    for (i = 4; i < 16; i = i + 1) wr(i, 16'hFF80 + i, 1);
    rd_all;
    // write with no enable must not change
    inst_dest = 16'h0010; reg_dest_val = 16'h5555; step; inst_dest = 0;
    rd_all;
    // write to r4 does not disturb others
    wr(4, 16'h1357, 0); rd_all;
    // increments
    for (i = 4; i < 16; i = i + 1) begin inc(i, 0); rd(i); end
    for (i = 4; i < 16; i = i + 1) begin inc(i, 1); rd(i); end
    rd_all;
    // increment wrap
    wr(5, 16'hFFFF, 0); inc(5, 0); rd(5);
    // SP writes
    reg_sp_val = 16'h0200; reg_sp_wr = 1; step; reg_sp_wr = 0; exp[1] = 16'h0200; rd(1);
    inst_dest = 2; reg_dest_val = 16'h0300; reg_dest_wr = 1; inst_bw = 0; step;
    reg_dest_wr = 0; inst_dest = 0; exp[1] = 16'h0300; rd(1);
    inc(1, 0); rd(1);
    // PC write signals
    inst_dest = 1; reg_dest_val = 16'h1FF0; reg_dest_wr = 1; inst_bw = 0; #1;
    if (pc_sw_wr !== 1 || pc_sw !== 16'h1FF0) fail("pc_sw dest");
    inst_bw = 1; reg_dest_val = 16'h12AB; #1;
    if (pc_sw !== 16'h00AB) fail("pc_sw byte");
    reg_dest_wr = 0; #1;
    if (pc_sw_wr !== 0) fail("pc_sw_wr idle");
    inst_dest = 0; inst_bw = 0; reg_pc_call = 1; reg_dest_val = 16'h4444; #1;
    if (pc_sw_wr !== 1 || pc_sw !== 16'h4444) fail("pc call");
    reg_pc_call = 0; #1;
    if (pc_sw_wr !== 0) fail("pc_sw_wr after call");

    // status register via dest write
    wr(2, 16'h01FF, 0); rd(2); chk_sr;
    wr(2, 16'h0000, 0); rd(2); chk_sr;
    wr(2, 16'h01FF, 1); rd(2); chk_sr; // byte: V cleared
    for (i = 0; i < 9; i = i + 1) begin
      wr(2, 16'h0000, 0);
      wr(2, 16'h1 << i, 0); rd(2); chk_sr;
    end
    // reg_sr_wr path
    wr(2, 0, 0);
    inst_dest = 0; reg_dest_val = 16'h00B8; reg_sr_wr = 1; step; reg_sr_wr = 0;
    exp[2] = 16'h00B8; rd(2); chk_sr;
    // ALU status writes
    wr(2, 0, 0);
    for (i = 0; i < 16; i = i + 1) begin
      alu_stat = i[3:0]; alu_stat_wr = 4'hF; step; alu_stat_wr = 0; alu_stat = 0;
      exp[2] = {exp[2][15:9], i[3], exp[2][7:3], i[2], i[1], i[0]};
      rd(2); chk_sr;
    end
    // selective ALU write retains others
    wr(2, 16'h01FF, 0);
    for (i = 0; i < 4; i = i + 1) begin
      alu_stat = 4'h0; alu_stat_wr = 4'h1 << i; step; alu_stat_wr = 0; alu_stat = 0;
      case (i) 0: exp[2][0] = 0; 1: exp[2][1] = 0; 2: exp[2][2] = 0; 3: exp[2][8] = 0; endcase
      rd(2); chk_sr;
    end
    // ALU stat overrides written flag bits; other bits from dest value
    wr(2, 0, 0);
    inst_dest = 4; reg_dest_val = 16'h01FF; reg_dest_wr = 1; alu_stat = 4'h0; alu_stat_wr = 4'h3;
    step; reg_dest_wr = 0; inst_dest = 0; alu_stat_wr = 0;
    exp[2] = 16'h01FC; rd(2); chk_sr;
    // SR clear
    wr(2, 16'h01FF, 0);
    reg_sr_clr = 1; step; reg_sr_clr = 0; exp[2] = 0; rd(2); chk_sr;
    rd_all;

    // reset clears everything
    puc = 1; step; puc = 0;
    for (i = 0; i < 16; i = i + 1) exp[i] = 0;
    rd_all;
    if (status !== 0 || gie || cpuoff || oscoff || scg1) fail("reset flags");

    $display("ALL TESTS PASSED");
    $finish;
  end
endmodule
