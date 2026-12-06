module tb_REQ_DESTINATION_READ;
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
    .cpuoff(cpuoff), .gie(gie), .oscoff(oscoff), .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr), .reg_dest(reg_dest), .reg_src(reg_src),
    .scg1(scg1), .status(status), .alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr), .inst_bw(inst_bw), .inst_dest(inst_dest),
    .inst_src(inst_src), .mclk(mclk), .pc(pc), .puc(puc),
    .reg_dest_val(reg_dest_val), .reg_dest_wr(reg_dest_wr),
    .reg_pc_call(reg_pc_call), .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr), .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr), .reg_incr(reg_incr));

  always #5 mclk = ~mclk;

  reg [15:0] exp [0:15];
  integer i;

  task chk(input integer n);
    begin
      inst_dest = 16'h1 << n;
      #1;
      if (n == 2) begin
        if (reg_dest[0] !== status[0] || reg_dest[1] !== status[1] ||
            reg_dest[2] !== status[2] || reg_dest[8] !== status[3] ||
            reg_dest[3] !== gie || reg_dest[4] !== cpuoff ||
            reg_dest[5] !== oscoff || reg_dest[7] !== scg1)
          $fatal(1, "FAIL: [REQ_DESTINATION_READ] r2 read mismatch %h", reg_dest);
      end else if (reg_dest !== exp[n])
        $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h exp %h", n, reg_dest, exp[n]);
    end
  endtask

  initial begin
    puc = 1; alu_stat = 0; alu_stat_wr = 0; inst_bw = 0; inst_dest = 0;
    inst_src = 0; pc = 16'h1234; reg_dest_val = 0; reg_sp_val = 0;
    reg_dest_wr = 0; reg_pc_call = 0; reg_sp_wr = 0; reg_sr_wr = 0;
    reg_sr_clr = 0; reg_incr = 0;
    repeat (3) @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    // r0 follows pc
    for (i = 0; i < 4; i = i + 1) begin
      pc = (i == 0) ? 16'h0000 : (i == 1) ? 16'hFFFE : (i == 2) ? 16'hA5A4 : 16'h5A5A;
      exp[0] = pc;
      chk(0);
    end
    // write r1, r3..r15
    for (i = 1; i < 16; i = i + 1) begin
      if (i != 2) begin
        @(negedge mclk);
        inst_dest = 16'h1 << i;
        reg_dest_val = 16'h1111 * i + 16'h0203 + i;
        exp[i] = reg_dest_val;
        reg_dest_wr = 1;
        @(negedge mclk);
        reg_dest_wr = 0;
      end
    end
    // write r2 with a pattern
    @(negedge mclk);
    inst_dest = 16'h0004; reg_dest_val = 16'h0108; reg_dest_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    // read all, forward then reverse
    for (i = 0; i < 16; i = i + 1) chk(i);
    for (i = 15; i >= 0; i = i - 1) chk(i);
    // r0 still follows pc after other activity
    pc = 16'hBEEF; exp[0] = pc; chk(0);
    $display("PASS: [REQ_DESTINATION_READ]");
    $finish;
  end
endmodule
