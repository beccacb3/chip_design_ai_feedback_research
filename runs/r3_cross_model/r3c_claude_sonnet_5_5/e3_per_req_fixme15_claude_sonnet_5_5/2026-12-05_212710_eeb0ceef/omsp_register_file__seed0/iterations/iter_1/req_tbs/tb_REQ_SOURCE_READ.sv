module tb_REQ_SOURCE_READ;
  reg mclk = 0;
  reg puc = 1;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 0, reg_dest_val = 0, reg_sp_val = 0;
  reg reg_dest_wr = 0, reg_pc_call = 0, reg_sp_wr = 0, reg_sr_wr = 0, reg_sr_clr = 0, reg_incr = 0;
  wire cpuoff, gie, oscoff, pc_sw_wr, scg1;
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
  reg [15:0] mask;
  reg [15:0] cur_r2;

  task clr_ctl;
    begin
      reg_dest_wr = 0; reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
      inst_dest = 0; alu_stat_wr = 0;
    end
  endtask

  task wr(input integer n, input [15:0] v);
    begin
      @(negedge mclk);
      inst_bw = 0; inst_dest = 16'h1 << n; reg_dest_val = v; alu_stat_wr = 0;
      if (n == 1) begin reg_sp_wr = 1; reg_sp_val = v; end
      else if (n == 2) begin reg_dest_wr = 1; reg_sr_wr = 1; end
      else if (n != 0) reg_dest_wr = 1;
      @(negedge mclk);
      clr_ctl;
    end
  endtask

  task rd(input integer n);
    begin
      @(negedge mclk);
      inst_src = 16'h1 << n;
      reg_sr_clr = 0;
      #1;
      mask = (n == 2) ? 16'h01F9 : 16'hFFFF;
      if ((reg_src & mask) !== (exp[n] & mask))
        $fatal(1, "FAIL: [REQ_SOURCE_READ] r%0d read %h expected %h", n, reg_src, exp[n]);
    end
  endtask

  initial begin
    @(negedge mclk);
    @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    pc = 16'h1234; inst_src = 16'h0001; #1;
    if (reg_src !== 16'h1234) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 != pc");
    pc = 16'hABCE; #1;
    if (reg_src !== 16'hABCE) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 != new pc");
    for (i = 1; i < 16; i = i + 1) begin
      exp[i] = (16'h0101 * i) ^ 16'h5AA5 ^ (i << 9);
      wr(i, exp[i]);
    end
    for (i = 1; i < 16; i = i + 1) rd(i);
    for (i = 15; i >= 1; i = i - 1) rd(i);
    @(negedge mclk);
    pc = 16'h0F0E; inst_src = 16'h0001; #1;
    if (reg_src !== 16'h0F0E) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 reread");
    // sr_clr forces r2 read; assert only within a clock-low window
    for (i = 0; i < 16; i = i + 1) begin
      wr(2, exp[2]);
      @(negedge mclk);
      inst_src = 16'h1 << i; reg_sr_clr = 1; #1;
      if ((reg_src & 16'h01F9) !== (exp[2] & 16'h01F9))
        $fatal(1, "FAIL: [REQ_SOURCE_READ] sr_clr src sel %0d did not read r2: %h", i, reg_src);
      reg_sr_clr = 0;
    end
    @(negedge mclk);
    reg_sr_clr = 0;
    inst_src = 16'h0001; #1;
    if (reg_src !== pc) $fatal(1, "FAIL: [REQ_SOURCE_READ] r0 after sr_clr release");
    $display("PASS: [REQ_SOURCE_READ]");
    $finish;
  end
endmodule
