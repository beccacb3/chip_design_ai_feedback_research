module tb_REQ_DESTINATION_READ;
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
        $fatal(1, "FAIL: [REQ_DESTINATION_READ] r%0d read %h expected %h", n, reg_dest, e);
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
    $finish;
  end
endmodule
