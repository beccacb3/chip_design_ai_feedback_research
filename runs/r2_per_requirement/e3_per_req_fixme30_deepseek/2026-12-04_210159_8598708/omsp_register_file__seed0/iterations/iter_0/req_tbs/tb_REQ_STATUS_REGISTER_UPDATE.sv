`timescale 1ns/1ps

module tb_REQ_STATUS_REGISTER_UPDATE;

  // DUT signals
  logic        cpuoff;
  logic        gie;
  logic        oscoff;
  logic [15:0] pc_sw;
  logic        pc_sw_wr;
  logic [15:0] reg_dest;
  logic [15:0] reg_src;
  logic        scg1;
  logic  [3:0] status;
  
  logic  [3:0] alu_stat;
  logic  [3:0] alu_stat_wr;
  logic        inst_bw;
  logic [15:0] inst_dest;
  logic [15:0] inst_src;
  logic        mclk;
  logic [15:0] pc;
  logic        puc;
  logic [15:0] reg_dest_val;
  logic        reg_dest_wr;
  logic        reg_pc_call;
  logic [15:0] reg_sp_val;
  logic        reg_sp_wr;
  logic        reg_sr_wr;
  logic        reg_sr_clr;
  logic        reg_incr;

  // DUT instantiation
  omsp_register_file dut (
    .cpuoff(cpuoff),
    .gie(gie),
    .oscoff(oscoff),
    .pc_sw(pc_sw),
    .pc_sw_wr(pc_sw_wr),
    .reg_dest(reg_dest),
    .reg_src(reg_src),
    .scg1(scg1),
    .status(status),
    .alu_stat(alu_stat),
    .alu_stat_wr(alu_stat_wr),
    .inst_bw(inst_bw),
    .inst_dest(inst_dest),
    .inst_src(inst_src),
    .mclk(mclk),
    .pc(pc),
    .puc(puc),
    .reg_dest_val(reg_dest_val),
    .reg_dest_wr(reg_dest_wr),
    .reg_pc_call(reg_pc_call),
    .reg_sp_val(reg_sp_val),
    .reg_sp_wr(reg_sp_wr),
    .reg_sr_wr(reg_sr_wr),
    .reg_sr_clr(reg_sr_clr),
    .reg_incr(reg_incr)
  );

  // Clock generation
  initial mclk = 0;
  always #5 mclk = ~mclk;

  // Testbench control
  initial begin
    // Initialize all inputs
    alu_stat = 4'b0000;
    alu_stat_wr = 4'b0000;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    pc = 16'h0000;
    puc = 1;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 0;
    reg_pc_call = 0;
    reg_sp_val = 16'h0000;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;

    // Reset
    @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    
    // Test 1: sr_clear_active - clear status register
    @(negedge mclk);
    reg_sr_clr = 1;
    @(negedge mclk);
    reg_sr_clr = 0;
    @(negedge mclk);
    if (status !== 4'b0000) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_clear_active - status not cleared");
    if (cpuoff !== 0 || gie !== 0 || oscoff !== 0 || scg1 !== 0) 
      $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_clear_active - control bits not cleared");

    // Test 2: sr_write_update - write full status register via r2_wr
    @(negedge mclk);
    inst_dest = 16'h0004; // r2
    reg_dest_val = 16'h00FF; // all flags set + upper bits
    reg_dest_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    @(negedge mclk);
    if (status !== 4'b1111) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_write_update - status flags not updated");
    if (cpuoff !== 1 || gie !== 1 || oscoff !== 1 || scg1 !== 1) 
      $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_write_update - control bits not updated");

    // Test 3: sr_retain_flags - flags retain when no write signals
    @(negedge mclk);
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    alu_stat_wr = 4'b0000;
    alu_stat = 4'b0000;
    @(negedge mclk);
    if (status !== 4'b1111) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_retain_flags - flags not retained");

    // Test 4: alu_flag_0_write_0 - carry flag not updated when write bit 0
    @(negedge mclk);
    alu_stat = 4'b0001;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
    if (status[0] !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_0 - carry flag changed");

    // Test 5: alu_flag_0_write_1 - carry flag updated when write bit 0
    @(negedge mclk);
    alu_stat = 4'b0000;
    alu_stat_wr = 4'b0001;
    @(negedge mclk);
    if (status[0] !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_1 - carry flag not updated");

    // Test 6: alu_flag_1_write_0 - zero flag not updated when write bit 1
    @(negedge mclk);
    alu_stat = 4'b0010;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
    if (status[1] !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_0 - zero flag changed");

    // Test 7: alu_flag_1_write_1 - zero flag updated when write bit 1
    @(negedge mclk);
    alu_stat = 4'b0000;
    alu_stat_wr = 4'b0010;
    @(negedge mclk);
    if (status[1] !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_1 - zero flag not updated");

    // Test 8: alu_flag_2_write_0 - negative flag not updated when write bit 2
    @(negedge mclk);
    alu_stat = 4'b0100;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
    if (status[2] !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_0 - negative flag changed");

    // Test 9: alu_flag_2_write_1 - negative flag updated when write bit 2
    @(negedge mclk);
    alu_stat = 4'b0000;
    alu_stat_wr = 4'b0100;
    @(negedge mclk);
    if (status[2] !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_1 - negative flag not updated");

    // Test 10: alu_flag_3_write_0 - overflow flag not updated when write bit 3
    @(negedge mclk);
    alu_stat = 4'b1000;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
    if (status[3] !== 1'b1) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_0 - overflow flag changed");

    // Test 11: alu_flag_3_write_1 - overflow flag updated when write bit 3
    @(negedge mclk);
    alu_stat = 4'b0000;
    alu_stat_wr = 4'b1000;
    @(negedge mclk);
    if (status[3] !== 1'b0) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_1 - overflow flag not updated");

    // Test 12: alu_priority_over_sr_write - ALU update takes priority over r2 write
    @(negedge mclk);
    // First set status to known value
    inst_dest = 16'h0004;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    @(negedge mclk);
    
    // Now test priority: ALU write with r2 write simultaneously
    alu_stat = 4'b1010;
    alu_stat_wr = 4'b1111;
    inst_dest = 16'h0004;
    reg_dest_val = 16'h0101;
    reg_dest_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
    // ALU should take priority for flags, but upper bits from r2 write
    if (status !== 4'b1010) $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write - ALU priority not respected");
    if (cpuoff !== 0 || gie !== 1 || oscoff !== 0 || scg1 !== 1) 
      $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write - upper bits not updated from r2 write");

    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    $finish;
  end

endmodule
