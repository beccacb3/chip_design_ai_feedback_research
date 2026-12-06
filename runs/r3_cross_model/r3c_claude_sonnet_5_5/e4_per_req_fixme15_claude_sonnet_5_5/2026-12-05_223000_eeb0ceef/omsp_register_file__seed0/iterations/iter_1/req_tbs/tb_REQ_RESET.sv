module tb_REQ_RESET;
  reg [3:0] alu_stat = 0, alu_stat_wr = 0;
  reg inst_bw = 0;
  reg [15:0] inst_dest = 0, inst_src = 0, pc = 16'h1234;
  reg mclk = 0, puc = 0;
  reg [15:0] reg_dest_val = 0, reg_sp_val = 0;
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

  integer i;

  task clk; begin @(posedge mclk); #1; end endtask

  task idle; begin
    reg_dest_wr = 0; reg_sp_wr = 0; reg_sr_wr = 0; reg_sr_clr = 0; reg_incr = 0;
    alu_stat_wr = 0; inst_dest = 0;
  end endtask

  task wr(input integer r, input [15:0] v); begin
    inst_dest = 16'h1 << r; reg_dest_val = v; reg_dest_wr = 1;
    clk; reg_dest_wr = 0; inst_dest = 0;
  end endtask

  task fill; begin
    for (i = 1; i < 16; i = i + 1) wr(i, 16'hA5A5 ^ (i * 16'h1111) | 16'h0101);
    // SR set with all bits
    inst_dest = 16'h4; reg_dest_val = 16'hFFFF; reg_sr_wr = 1; clk; reg_sr_wr = 0; inst_dest = 0;
  end endtask

  task check_zero; begin
    for (i = 1; i < 16; i = i + 1) begin
      inst_src = 16'h1 << i; inst_dest = 16'h1 << i; #1;
      if (reg_src !== 16'h0) $fatal(1, "FAIL: [REQ_RESET] reg_src r%0d not zero: %h", i, reg_src);
      if (reg_dest !== 16'h0) $fatal(1, "FAIL: [REQ_RESET] reg_dest r%0d not zero: %h", i, reg_dest);
    end
    if (status !== 4'h0) $fatal(1, "FAIL: [REQ_RESET] status not zero");
    if (cpuoff !== 0 || gie !== 0 || oscoff !== 0 || scg1 !== 0)
      $fatal(1, "FAIL: [REQ_RESET] control bits not zero");
    inst_src = 0; inst_dest = 0;
  end endtask

  task do_puc; begin
    #2 puc = 1; #2; clk; clk; puc = 0; #1;
  end endtask

  initial begin
    // initial reset to get defined state
    puc = 1; clk; clk; puc = 0; #1;
    // puc_asserted
    fill;
    do_puc;
    check_zero;
    // puc_with_dest_write
    fill;
    #2 puc = 1;
    inst_dest = 16'h0020; reg_dest_val = 16'hBEEF; reg_dest_wr = 1;
    clk; clk; puc = 0; #1;
    idle;
    check_zero;
    // puc_with_sr_write
    fill;
    #2 puc = 1;
    inst_dest = 16'h0004; reg_dest_val = 16'hFFFF; reg_sr_wr = 1;
    alu_stat = 4'hF; alu_stat_wr = 4'hF;
    clk; clk; puc = 0; #1;
    idle;
    check_zero;
    // stays zero after puc release with no writes
    clk; clk;
    check_zero;
    $display("PASS: [REQ_RESET]");
    $finish;
  end
endmodule
