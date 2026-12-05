module tb_omsp_register_file;

  // DUT signals
  logic        cpuoff, gie, oscoff, scg1;
  logic [15:0] pc_sw;
  logic        pc_sw_wr;
  logic [15:0] reg_dest, reg_src;
  logic  [3:0] status;
  logic  [3:0] alu_stat;
  logic  [3:0] alu_stat_wr;
  logic        inst_bw;
  logic [15:0] inst_dest, inst_src;
  logic        mclk = 0;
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

  // Expected state
  logic [15:0] exp_regs [0:15];
  logic [15:0] exp_pc;
  logic [15:0] exp_pc_sw;
  logic        exp_pc_sw_wr;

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
  always #5 mclk = ~mclk;

  // Helper task: apply stimulus and wait for clock edge
  task automatic apply_and_wait;
    @(posedge mclk);
    #1;
  endtask

  // Helper task: reset DUT
  task automatic do_reset;
    puc = 1;
    reg_dest_wr = 0;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
    reg_pc_call = 0;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    reg_dest_val = 16'h0000;
    reg_sp_val = 16'h0000;
    pc = 16'h0000;
    apply_and_wait;
    puc = 0;
    apply_and_wait;
    // Initialize expected state
    foreach (exp_regs[i]) exp_regs[i] = 16'h0000;
    exp_pc = 16'h0000;
    exp_pc_sw = 16'h0000;
    exp_pc_sw_wr = 0;
  endtask

  // Helper: one-hot encode register index
  function automatic [15:0] one_hot(input [3:0] idx);
    one_hot = 16'h0001 << idx;
  endfunction

  // Helper: get source register index from inst_src_in
  function automatic [3:0] get_src_idx;
    logic [15:0] src;
    src = reg_sr_clr ? 16'h0004 : inst_src;
    for (int i = 0; i < 16; i++) begin
      if (src[i]) return i[3:0];
    end
    return 0;
  endfunction

  // Helper: get destination register index
  function automatic [3:0] get_dest_idx;
    for (int i = 0; i < 16; i++) begin
      if (inst_dest[i]) return i[3:0];
    end
    return 0;
  endfunction

  // Helper: check outputs
  task automatic check_outputs(string tag);
    logic [3:0] src_idx, dest_idx;
    src_idx = get_src_idx;
    dest_idx = get_dest_idx;
    
    // Check reg_src
    if (reg_src !== exp_regs[src_idx]) begin
      $display("FAIL [%s] reg_src mismatch: expected %04h, got %04h", tag, exp_regs[src_idx], reg_src);
      $fatal(1);
    end
    // Check reg_dest
    if (reg_dest !== exp_regs[dest_idx]) begin
      $display("FAIL [%s] reg_dest mismatch: expected %04h, got %04h", tag, exp_regs[dest_idx], reg_dest);
      $fatal(1);
    end
    // Check status outputs
    if (status !== exp_regs[2][3:0]) begin
      $display("FAIL [%s] status mismatch: expected %01h, got %01h", tag, exp_regs[2][3:0], status);
      $fatal(1);
    end
    if (gie !== exp_regs[2][3]) begin
      $display("FAIL [%s] gie mismatch: expected %01h, got %01h", tag, exp_regs[2][3], gie);
      $fatal(1);
    end
    if (cpuoff !== exp_regs[2][4]) begin
      $display("FAIL [%s] cpuoff mismatch: expected %01h, got %01h", tag, exp_regs[2][4], cpuoff);
      $fatal(1);
    end
    if (oscoff !== exp_regs[2][5]) begin
      $display("FAIL [%s] oscoff mismatch: expected %01h, got %01h", tag, exp_regs[2][5], oscoff);
      $fatal(1);
    end
    if (scg1 !== exp_regs[2][7]) begin
      $display("FAIL [%s] scg1 mismatch: expected %01h, got %01h", tag, exp_regs[2][7], scg1);
      $fatal(1);
    end
    // Check pc_sw
    if (pc_sw !== exp_pc_sw) begin
      $display("FAIL [%s] pc_sw mismatch: expected %04h, got %04h", tag, exp_pc_sw, pc_sw);
      $fatal(1);
    end
    if (pc_sw_wr !== exp_pc_sw_wr) begin
      $display("FAIL [%s] pc_sw_wr mismatch: expected %01h, got %01h", tag, exp_pc_sw_wr, pc_sw_wr);
      $fatal(1);
    end
  endtask

  // Helper: write to register
  task automatic write_reg(input [3:0] idx, input [15:0] val, input bw);
    reg_dest_wr = 1;
    inst_dest = one_hot(idx);
    reg_dest_val = val;
    inst_bw = bw;
    // Update expected
    if (bw) begin
      exp_regs[idx] = {8'h00, val[7:0]};
    end else begin
      exp_regs[idx] = val;
    end
    if (idx == 1) exp_regs[1][0] = 0; // SP bit 0 masked
    apply_and_wait;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    #1;
  endtask

  // Helper: increment register
  task automatic incr_reg(input [3:0] idx, input bw);
    reg_incr = 1;
    inst_src = one_hot(idx);
    inst_bw = bw;
    // Update expected
    if (bw) begin
      exp_regs[idx] = exp_regs[idx] + 16'h0001;
    end else begin
      exp_regs[idx] = exp_regs[idx] + 16'h0002;
    end
    if (idx == 1) exp_regs[1][0] = 0; // SP bit 0 masked
    apply_and_wait;
    reg_incr = 0;
    inst_src = 16'h0000;
    inst_bw = 0;
    #1;
  endtask

  // Test groups
  initial begin
    // [REQ_RESET] tests
    do_reset;
    // Check reset state
    foreach (exp_regs[i]) begin
      if (exp_regs[i] !== 16'h0000) begin
        $display("FAIL [REQ_RESET] register %0d not zero", i);
        $fatal(1);
      end
    end
    check_outputs("REQ_RESET");
    $display("PASS: REQ_RESET basic");

    // Reset with dest write pending
    reg_dest_wr = 1;
    inst_dest = one_hot(3);
    reg_dest_val = 16'h1234;
    puc = 1;
    apply_and_wait;
    puc = 0;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    #1;
    if (exp_regs[3] !== 16'h0000) begin
      $display("FAIL [REQ_RESET] puc_with_dest_write: r3 not zero");
      $fatal(1);
    end
    check_outputs("REQ_RESET");
    $display("PASS: REQ_RESET puc_with_dest_write");

    // Reset with SR write pending
    reg_sr_wr = 1;
    inst_dest = one_hot(2);
    reg_dest_val = 16'h00FF;
    puc = 1;
    apply_and_wait;
    puc = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    #1;
    if (exp_regs[2] !== 16'h0000) begin
      $display("FAIL [REQ_RESET] puc_with_sr_write: r2 not zero");
      $fatal(1);
    end
    check_outputs("REQ_RESET");
    $display("PASS: REQ_RESET puc_with_sr_write");

    // [REQ_DEST_REGISTER_WRITE] tests
    // Word writes to all registers
    for (int i = 1; i <= 15; i++) begin
      if (i == 2) continue; // Skip SR, tested separately
      write_reg(i[3:0], 16'hA5A5, 0);
      check_outputs("REQ_DEST_REGISTER_WRITE");
    end
    $display("PASS: REQ_DEST_REGISTER_WRITE word writes");

    // Byte writes to all registers
    for (int i = 1; i <= 15; i++) begin
      if (i == 2) continue;
      write_reg(i[3:0], 16'hFF5A, 1);
      check_outputs("REQ_DEST_REGISTER_WRITE");
    end
    $display("PASS: REQ_DEST_REGISTER_WRITE byte writes");

    // Byte write with nonzero upper byte
    write_reg(3, 16'hAB12, 1);
    if (exp_regs[3] !== 16'h0012) begin
      $display("FAIL [REQ_DEST_REGISTER_WRITE] byte_write_nonzero_upper_byte");
      $fatal(1);
    end
    check_outputs("REQ_DEST_REGISTER_WRITE");
    $display("PASS: REQ_DEST_REGISTER_WRITE byte_write_nonzero_upper_byte");

    // Odd stack pointer destination
    write_reg(1, 16'h1235, 0);
    if (exp_regs[1] !== 16'h1234) begin
      $display("FAIL [REQ_DEST_REGISTER_WRITE] odd_stack_pointer_destination");
      $fatal(1);
    end
    check_outputs("REQ_DEST_REGISTER_WRITE");
    $display("PASS: REQ_DEST_REGISTER_WRITE odd_stack_pointer_destination");

    // [REQ_STACK_POINTER_WRITE] tests
    // SP write active
    reg_sp_wr = 1;
    reg_sp_val = 16'h2000;
    exp_regs[1] = 16'h2000;
    apply_and_wait;
    reg_sp_wr = 0;
    #1;
    check_outputs("REQ_STACK_POINTER_WRITE");
    $display("PASS: REQ_STACK_POINTER_WRITE sp_write_active");

    // SP write odd value
    reg_sp_wr = 1;
    reg_sp_val = 16'h2001;
    exp_regs[1] = 16'h2000;
    apply_and_wait;
    reg_sp_wr = 0;
    #1;
    check_outputs("REQ_STACK_POINTER_WRITE");
    $display("PASS: REQ_STACK_POINTER_WRITE sp_write_odd_value");

    // SP write with increment
    reg_sp_wr = 1;
    reg_sp_val = 16'h3000;
    reg_incr = 1;
    inst_src = one_hot(1);
    exp_regs[1] = 16'h3000; // SP write takes priority
    apply_and_wait;
    reg_sp_wr = 0;
    reg_incr = 0;
    inst_src = 16'h0000;
    #1;
    check_outputs("REQ_STACK_POINTER_WRITE");
    $display("PASS: REQ_STACK_POINTER_WRITE sp_write_with_increment");

    // Destination write priority over SP write
    reg_sp_wr = 1;
    reg_sp_val = 16'h4000;
    reg_dest_wr = 1;
    inst_dest = one_hot(1);
    reg_dest_val = 16'h5000;
    exp_regs[1] = 16'h5000;
    apply_and_wait;
    reg_sp_wr = 0;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    #1;
    check_outputs("REQ_STACK_POINTER_WRITE");
    $display("PASS: REQ_STACK_POINTER_WRITE destination_write_priority");

    // [REQ_REGISTER_INCREMENT] tests
    // Word increments
    for (int i = 1; i <= 15; i++) begin
      if (i == 2) continue;
      write_reg(i[3:0], 16'h1000, 0);
      incr_reg(i[3:0], 0);
      check_outputs("REQ_REGISTER_INCREMENT");
    end
    $display("PASS: REQ_REGISTER_INCREMENT word increments");

    // Byte increments
    for (int i = 1; i <= 15; i++) begin
      if (i == 2) continue;
      write_reg(i[3:0], 16'h1000, 0);
      incr_reg(i[3:0], 1);
      check_outputs("REQ_REGISTER_INCREMENT");
    end
    $display("PASS: REQ_REGISTER_INCREMENT byte increments");

    // Word increment wraparound
    write_reg(3, 16'hFFFE, 0);
    incr_reg(3, 0);
    if (exp_regs[3] !== 16'h0000) begin
      $display("FAIL [REQ_REGISTER_INCREMENT] word_increment_wraparound");
      $fatal(1);
    end
    check_outputs("REQ_REGISTER_INCREMENT");
    $display("PASS: REQ_REGISTER_INCREMENT word_increment_wraparound");

    // Byte increment wraparound
    write_reg(3, 16'h00FF, 0);
    incr_reg(3, 1);
    if (exp_regs[3] !== 16'h0000) begin
      $display("FAIL [REQ_REGISTER_INCREMENT] byte_increment_wraparound");
      $fatal(1);
    end
    check_outputs("REQ_REGISTER_INCREMENT");
    $display("PASS: REQ_REGISTER_INCREMENT byte_increment_wraparound");

    // Increment with SR clear
    write_reg(2, 16'h00FF, 0);
    reg_incr = 1;
    inst_src = 16'h0000;
    reg_sr_clr = 1;
    exp_regs[2] = 16'h0000; // SR clear takes priority
    apply_and_wait;
    reg_incr = 0;
    reg_sr_clr = 0;
    #1;
    check_outputs("REQ_REGISTER_INCREMENT");
    $display("PASS: REQ_REGISTER_INCREMENT increment_with_sr_clr");

    // [REQ_STATUS_REGISTER_UPDATE] tests
    // SR clear active
    write_reg(2, 16'h00FF, 0);
    reg_sr_clr = 1;
    exp_regs[2] = 16'h0000;
    apply_and_wait;
    reg_sr_clr = 0;
    #1;
    check_outputs("REQ_STATUS_REGISTER_UPDATE");
    $display("PASS: REQ_STATUS_REGISTER_UPDATE sr_clear_active");

    // SR write update
    reg_sr_wr = 1;
    inst_dest = one_hot(2);
    reg_dest_val = 16'h00A5;
    exp_regs[2] = 16'h00A5;
    apply_and_wait;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    #1;
    check_outputs("REQ_STATUS_REGISTER_UPDATE");
    $display("PASS: REQ_STATUS_REGISTER_UPDATE sr_write_update");

    // SR retain flags
    write_reg(2, 16'h0005, 0);
    alu_stat = 4'hA;
    alu_stat_wr = 4'h0;
    apply_and_wait;
    if (exp_regs[2] !== 16'h0005) begin
      $display("FAIL [REQ_STATUS_REGISTER_UPDATE] sr_retain_flags");
      $fatal(1);
    end
    check_outputs("REQ_STATUS_REGISTER_UPDATE");
    $display("PASS: REQ_STATUS_REGISTER_UPDATE sr_retain_flags");

    // ALU flag updates
    for (int flag_idx = 0; flag_idx < 4; flag_idx++) begin
      // Write 0
      write_reg(2, 16'h0000, 0);
      alu_stat = 4'h0;
      alu_stat_wr = 4'h1 << flag_idx;
      exp_regs[2][flag_idx] = 0;
      apply_and_wait;
      check_outputs("REQ_STATUS_REGISTER_UPDATE");
      // Write 1
      alu_stat = 4'hF;
      alu_stat_wr = 4'h1 << flag_idx;
      exp_regs[2][flag_idx] = 1;
      apply_and_wait;
      check_outputs("REQ_STATUS_REGISTER_UPDATE");
    end
    $display("PASS: REQ_STATUS_REGISTER_UPDATE alu_flag updates");

    // ALU priority over SR write
    write_reg(2, 16'h0000, 0);
    reg_sr_wr = 1;
    inst_dest = one_hot(2);
    reg_dest_val = 16'h00FF;
    alu_stat = 4'h5;
    alu_stat_wr = 4'hF;
    exp_regs[2] = 16'h0005; // ALU takes priority
    apply_and_wait;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    #1;
    check_outputs("REQ_STATUS_REGISTER_UPDATE");
    $display("PASS: REQ_STATUS_REGISTER_UPDATE alu_priority_over_sr_write");

    // [REQ_STATUS_OUTPUTS] tests
    // Status flags output
    write_reg(2, 16'h000F, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS status_flags_output");

    // GIE set
    write_reg(2, 16'h0008, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS gie_output_set");

    // CPUOFF set
    write_reg(2, 16'h0010, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS cpuoff_output_set");

    // OSCOFF set
    write_reg(2, 16'h0020, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS oscoff_output_set");

    // SCG1 set
    write_reg(2, 16'h0080, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS scg1_output_set");

    // GIE clear
    write_reg(2, 16'h0000, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS gie_output_clear");

    // CPUOFF clear
    write_reg(2, 16'h0000, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS cpuoff_output_clear");

    // OSCOFF clear
    write_reg(2, 16'h0000, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS oscoff_output_clear");

    // SCG1 clear
    write_reg(2, 16'h0000, 0);
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS scg1_output_clear");

    // CPUOFF immediate write
    reg_sr_wr = 1;
    inst_dest = one_hot(2);
    reg_dest_val = 16'h0010;
    exp_regs[2] = 16'h0010;
    apply_and_wait;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    #1;
    check_outputs("REQ_STATUS_OUTPUTS");
    $display("PASS: REQ_STATUS_OUTPUTS cpuoff_immediate_write");

    // [REQ_SOURCE_READ] tests
    // Read R0
    pc = 16'h1234;
    exp_pc = 16'h1234;
    inst_src = one_hot(0);
    #1;
    check_outputs("REQ_SOURCE_READ");
    $display("PASS: REQ_SOURCE_READ read_r0");

    // Read R2
    write_reg(2, 16'h00AA, 0);
    inst_src = one_hot(2);
    #1;
    check_outputs("REQ_SOURCE_READ");
    $display("PASS: REQ_SOURCE_READ read_r2");

    // Read R15
    write_reg(15, 16'hBEEF, 0);
    inst_src = one_hot(15);
    #1;
    check_outputs("REQ_SOURCE_READ");
    $display("PASS: REQ_SOURCE_READ read_r15");

    // Read with SR clear
    write_reg(2, 16'h00FF, 0);
    reg_sr_clr = 1;
    inst_src = one_hot(3);
    #1;
    check_outputs("REQ_SOURCE_READ");
    reg_sr_clr = 0;
    $display("PASS: REQ_SOURCE_READ read_with_sr_clr");

    // Read all other registers
    for (int i = 1; i <= 15; i++) begin
      if (i == 2) continue;
      write_reg(i[3:0], 16'h1000 + i, 0);
      inst_src = one_hot(i[3:0]);
      #1;
      check_outputs("REQ_SOURCE_READ");
    end
    $display("PASS: REQ_SOURCE_READ all registers");

    // [REQ_DESTINATION_READ] tests
    // Read dest R0
    pc = 16'h5678;
    exp_pc = 16'h5678;
    inst_dest = one_hot(0);
    #1;
    check_outputs("REQ_DESTINATION_READ");
    $display("PASS: REQ_DESTINATION_READ read_dest_r0");

    // Read dest R2
    write_reg(2, 16'h00BB, 0);
    inst_dest = one_hot(2);
    #1;
    check_outputs("REQ_DESTINATION_READ");
    $display("PASS: REQ_DESTINATION_READ read_dest_r2");

    // Read dest R15
    write_reg(15, 16'hCAFE, 0);
    inst_dest = one_hot(15);
    #1;
    check_outputs("REQ_DESTINATION_READ");
    $display("PASS: REQ_DESTINATION_READ read_dest_r15");

    // Read dest all other registers
    for (int i = 1; i <= 15; i++) begin
      if (i == 2) continue;
      write_reg(i[3:0], 16'h2000 + i, 0);
      inst_dest = one_hot(i[3:0]);
      #1;
      check_outputs("REQ_DESTINATION_READ");
    end
    $display("PASS: REQ_DESTINATION_READ all registers");

    // [REQ_PC_SWITCH] tests
    // PC write active
    reg_dest_wr = 1;
    inst_dest = one_hot(0);
    reg_dest_val = 16'h3000;
    exp_pc_sw = 16'h3000;
    exp_pc_sw_wr = 1;
    apply_and_wait;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    #1;
    check_outputs("REQ_PC_SWITCH");
    $display("PASS: REQ_PC_SWITCH pc_write_active");

    // PC call active
    reg_pc_call = 1;
    reg_dest_val = 16'h4000;
    exp_pc_sw = 16'h4000;
    exp_pc_sw_wr = 1;
    apply_and_wait;
    reg_pc_call = 0;
    #1;
    check_outputs("REQ_PC_SWITCH");
    $display("PASS: REQ_PC_SWITCH pc_call_active");

    // PC write byte mode
    reg_dest_wr = 1;
    inst_dest = one_hot(0);
    reg_dest_val = 16'hFF12;
    inst_bw = 1;
    exp_pc_sw = 16'h0012;
    exp_pc_sw_wr = 1;
    apply_and_wait;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    #1;
    check_outputs("REQ_PC_SWITCH");
    $display("PASS: REQ_PC_SWITCH pc_write_byte_mode");

    // PC write word mode
    reg_dest_wr = 1;
    inst_dest = one_hot(0);
    reg_dest_val = 16'hABCD;
    inst_bw = 0;
    exp_pc_sw = 16'hABCD;
    exp_pc_sw_wr = 1;
    apply_and_wait;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    #1;
    check_outputs("REQ_PC_SWITCH");
    $display("PASS: REQ_PC_SWITCH pc_write_word_mode");

    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
