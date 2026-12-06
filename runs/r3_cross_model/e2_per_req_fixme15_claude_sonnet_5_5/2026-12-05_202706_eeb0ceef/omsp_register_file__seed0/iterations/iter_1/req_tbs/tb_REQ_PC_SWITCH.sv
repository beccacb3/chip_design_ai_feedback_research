module tb_REQ_PC_SWITCH;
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
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw=%h exp=%h (bw=%b dst=%h wr=%b call=%b)", pc_sw, ev, bw, dst, wr, call);
      if (pc_sw_wr !== ew)
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr=%b exp=%b (bw=%b dst=%h wr=%b call=%b)", pc_sw_wr, ew, bw, dst, wr, call);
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
    $finish;
  end
endmodule
