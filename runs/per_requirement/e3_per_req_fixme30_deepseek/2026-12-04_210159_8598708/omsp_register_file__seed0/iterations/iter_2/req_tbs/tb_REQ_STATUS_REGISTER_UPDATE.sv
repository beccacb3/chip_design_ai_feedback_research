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

  // Task to write to status register via reg_sr_wr
  task write_sr(input [15:0] value);
    @(negedge mclk);
    inst_dest = 16'h0004; // r2 one-hot
    reg_dest_val = value;
    reg_dest_wr = 1;
    reg_sr_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    reg_dest_val = 16'h0000;
    @(negedge mclk);
  endtask

  // Task to apply ALU status update
  task apply_alu(input [3:0] stat, input [3:0] stat_wr);
    @(negedge mclk);
    alu_stat = stat;
    alu_stat_wr = stat_wr;
    @(negedge mclk);
    alu_stat = 4'b0000;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
  endtask

  // Task to check status and control bits
  task check_status(input [3:0] exp_status, input [3:0] exp_ctrl, input string test_name);
    if (status !== exp_status) 
      $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - status mismatch. Expected %b, got %b", test_name, exp_status, status);
    if ({cpuoff, gie, oscoff, scg1} !== exp_ctrl) 
      $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] %s - control bits mismatch. Expected %b, got %b", test_name, exp_ctrl, {cpuoff, gie, oscoff, scg1});
  endtask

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
    check_status(4'b0000, 4'b0000, "sr_clear_active");

    // Test 2: sr_write_update - write full status register via reg_sr_wr
    write_sr(16'h00FF); // all flags set + upper bits
    check_status(4'b1111, 4'b1111, "sr_write_update");

    // Test 3: sr_retain_flags - flags retain when no write signals
    @(negedge mclk);
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    alu_stat_wr = 4'b0000;
    alu_stat = 4'b0000;
    @(negedge mclk);
    check_status(4'b1111, 4'b1111, "sr_retain_flags");

    // Test 4: alu_flag_0_write_0 - carry flag not updated when write bit 0
    apply_alu(4'b0001, 4'b0000);
    check_status(4'b1111, 4'b1111, "alu_flag_0_write_0");

    // Test 5: alu_flag_0_write_1 - carry flag updated when write bit 0
    apply_alu(4'b0000, 4'b0001);
    check_status(4'b1110, 4'b1111, "alu_flag_0_write_1");

    // Test 6: alu_flag_1_write_0 - zero flag not updated when write bit 1
    apply_alu(4'b0010, 4'b0000);
    check_status(4'b1110, 4'b1111, "alu_flag_1_write_0");

    // Test 7: alu_flag_1_write_1 - zero flag updated when write bit 1
    apply_alu(4'b0000, 4'b0010);
    check_status(4'b1100, 4'b1111, "alu_flag_1_write_1");

    // Test 8: alu_flag_2_write_0 - negative flag not updated when write bit 2
    apply_alu(4'b0100, 4'b0000);
    check_status(4'b1100, 4'b1111, "alu_flag_2_write_0");

    // Test 9: alu_flag_2_write_1 - negative flag updated when write bit 2
    apply_alu(4'b0000, 4'b0100);
    check_status(4'b1000, 4'b1111, "alu_flag_2_write_1");

    // Test 10: alu_flag_3_write_0 - overflow flag not updated when write bit 3
    apply_alu(4'b1000, 4'b0000);
    check_status(4'b1000, 4'b1111, "alu_flag_3_write_0");

    // Test 11: alu_flag_3_write_1 - overflow flag updated when write bit 3
    apply_alu(4'b0000, 4'b1000);
    check_status(4'b0000, 4'b1111, "alu_flag_3_write_1");

    // Test 12: alu_priority_over_sr_write - ALU update takes priority over r2 write
    // First set status to known value
    write_sr(16'h0000);
    check_status(4'b0000, 4'b0000, "alu_priority_setup");
    
    // Now test priority: ALU write with r2 write simultaneously
    @(negedge mclk);
    alu_stat = 4'b1010;
    alu_stat_wr = 4'b1111;
    inst_dest = 16'h0004;
    reg_dest_val = 16'h0101;
    reg_dest_wr = 1;
    reg_sr_wr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    alu_stat_wr = 4'b0000;
    @(negedge mclk);
    // ALU should take priority for flags, but upper bits from r2 write
    // Upper bits [7:3] from reg_dest_val = 16'h0101 -> bits [7:3] = 00000
    // Control bits: cpuoff=0, gie=0, oscoff=0, scg1=0
    check_status(4'b1010, 4'b0000, "alu_priority_over_sr_write");

    $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
    $finish;
  end

endmodule
