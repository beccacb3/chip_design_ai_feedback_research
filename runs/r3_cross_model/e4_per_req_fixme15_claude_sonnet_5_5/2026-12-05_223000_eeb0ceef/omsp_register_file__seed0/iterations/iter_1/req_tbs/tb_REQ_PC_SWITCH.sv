module tb_REQ_PC_SWITCH;
  reg mclk = 0;
  reg puc = 0;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h1234, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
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

  task automatic check(input [15:0] dst, input [15:0] val, input bw, input wr, input call);
    reg [15:0] exp_val;
    reg exp_wr;
    begin
      @(negedge mclk);
      inst_dest = dst; reg_dest_val = val; inst_bw = bw;
      reg_dest_wr = wr; reg_pc_call = call;
      #2;
      exp_val = bw ? {8'h00, val[7:0]} : val;
      exp_wr = (dst[0] & wr) | call;
      if (pc_sw !== exp_val)
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw=%h exp=%h (dst=%h val=%h bw=%b wr=%b call=%b)",
               pc_sw, exp_val, dst, val, bw, wr, call);
      if (pc_sw_wr !== exp_wr)
        $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr=%b exp=%b (dst=%h wr=%b call=%b)",
               pc_sw_wr, exp_wr, dst, wr, call);
    end
  endtask

  integer i;
  initial begin
    // pc_write_word_mode
    check(16'h0001, 16'hABCD, 0, 1, 0);
    // pc_write_byte_mode
    check(16'h0001, 16'hABCD, 1, 1, 0);
    check(16'h0001, 16'hFF80, 1, 1, 0);
    // PC dest, no write
    check(16'h0001, 16'h5555, 0, 0, 0);
    // non-PC dest writes
    check(16'h0002, 16'h1234, 0, 1, 0);
    check(16'h8000, 16'h1234, 1, 1, 0);
    // pc_call_active
    check(16'h0004, 16'hBEEF, 0, 0, 1);
    check(16'h0004, 16'hBEEF, 1, 1, 1);
    check(16'h0001, 16'hCAFE, 0, 0, 1);
    check(16'h0000, 16'hCAFE, 0, 0, 0);
    // random
    for (i = 0; i < 300; i = i + 1)
      check(16'h0001 << ($urandom % 16), $urandom, $urandom % 2, $urandom % 2, $urandom % 2);
    check(16'h0000, $urandom, $urandom % 2, 1, 0);
    $display("PASS: [REQ_PC_SWITCH]");
    $finish;
  end
endmodule
