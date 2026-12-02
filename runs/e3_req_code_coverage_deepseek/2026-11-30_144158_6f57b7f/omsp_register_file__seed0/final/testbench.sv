module tb_omsp_register_file;

  // DUT signals
  logic        cpuoff, gie, oscoff, scg1;
  logic [15:0] pc_sw;
  logic        pc_sw_wr;
  logic [15:0] reg_dest, reg_src;
  logic  [3:0] status;
  logic  [3:0] alu_stat, alu_stat_wr;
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

  // Helper task: apply reset
  task apply_reset();
    integer i;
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
    @(negedge mclk);
    @(posedge mclk);
    #1;
    puc = 0;
    @(negedge mclk);
    // Initialize expected state
    for (i = 0; i < 16; i++) exp_regs[i] = 16'h0000;
    exp_pc = 16'h0000;
    exp_pc_sw = 16'h0000;
    exp_pc_sw_wr = 0;
  endtask

  // Helper task: wait for clock edge
  task wait_clk();
    @(negedge mclk);
    @(posedge mclk);
    #1;
  endtask

  // Helper task: set inputs for a cycle
  task set_inputs(
    input logic [15:0] i_inst_dest,
    input logic [15:0] i_inst_src,
    input logic        i_inst_bw,
    input logic        i_reg_dest_wr,
    input logic [15:0] i_reg_dest_val,
    input logic        i_reg_sp_wr,
    input logic [15:0] i_reg_sp_val,
    input logic        i_reg_sr_wr,
    input logic        i_reg_sr_clr,
    input logic        i_reg_incr,
    input logic        i_reg_pc_call,
    input logic  [3:0] i_alu_stat,
    input logic  [3:0] i_alu_stat_wr,
    input logic [15:0] i_pc
  );
    inst_dest = i_inst_dest;
    inst_src = i_inst_src;
    inst_bw = i_inst_bw;
    reg_dest_wr = i_reg_dest_wr;
    reg_dest_val = i_reg_dest_val;
    reg_sp_wr = i_reg_sp_wr;
    reg_sp_val = i_reg_sp_val;
    reg_sr_wr = i_reg_sr_wr;
    reg_sr_clr = i_reg_sr_clr;
    reg_incr = i_reg_incr;
    reg_pc_call = i_reg_pc_call;
    alu_stat = i_alu_stat;
    alu_stat_wr = i_alu_stat_wr;
    pc = i_pc;
  endtask

  // Helper task: check outputs
  task check_outputs(
    input string test_name,
    input logic [15:0] exp_reg_dest,
    input logic [15:0] exp_reg_src,
    input logic [15:0] exp_pc_sw_val,
    input logic        exp_pc_sw_wr_val,
    input logic [3:0]  exp_status,
    input logic        exp_cpuoff,
    input logic        exp_gie,
    input logic        exp_oscoff,
    input logic        exp_scg1
  );
    if (reg_dest !== exp_reg_dest) begin
      $fatal(1, "FAIL [%s]: reg_dest mismatch. Expected %04h, got %04h", test_name, exp_reg_dest, reg_dest);
    end
    if (reg_src !== exp_reg_src) begin
      $fatal(1, "FAIL [%s]: reg_src mismatch. Expected %04h, got %04h", test_name, exp_reg_src, reg_src);
    end
    if (pc_sw !== exp_pc_sw_val) begin
      $fatal(1, "FAIL [%s]: pc_sw mismatch. Expected %04h, got %04h", test_name, exp_pc_sw_val, pc_sw);
    end
    if (pc_sw_wr !== exp_pc_sw_wr_val) begin
      $fatal(1, "FAIL [%s]: pc_sw_wr mismatch. Expected %0b, got %0b", test_name, exp_pc_sw_wr_val, pc_sw_wr);
    end
    if (status !== exp_status) begin
      $fatal(1, "FAIL [%s]: status mismatch. Expected %04b, got %04b", test_name, exp_status, status);
    end
    if (cpuoff !== exp_cpuoff) begin
      $fatal(1, "FAIL [%s]: cpuoff mismatch. Expected %0b, got %0b", test_name, exp_cpuoff, cpuoff);
    end
    if (gie !== exp_gie) begin
      $fatal(1, "FAIL [%s]: gie mismatch. Expected %0b, got %0b", test_name, exp_gie, gie);
    end
    if (oscoff !== exp_oscoff) begin
      $fatal(1, "FAIL [%s]: oscoff mismatch. Expected %0b, got %0b", test_name, exp_oscoff, oscoff);
    end
    if (scg1 !== exp_scg1) begin
      $fatal(1, "FAIL [%s]: scg1 mismatch. Expected %0b, got %0b", test_name, exp_scg1, scg1);
    end
  endtask

  // Helper task: update expected state after write
  task update_exp_after_write(
    input logic [15:0] i_inst_dest,
    input logic        i_inst_bw,
    input logic [15:0] i_reg_dest_val
  );
    logic [15:0] val;
    integer i;
    val = i_reg_dest_val;
    if (i_inst_bw) val = {8'h00, val[7:0]};
    if (i_inst_dest[1]) val[0] = 0; // SP bit 0 mask
    for (i = 0; i < 16; i++) begin
      if (i_inst_dest[i]) exp_regs[i] = val;
    end
  endtask

  // Helper task: update expected state after increment
  task update_exp_after_incr(
    input logic [15:0] i_inst_src,
    input logic        i_inst_bw
  );
    logic [15:0] incr_val;
    integer i;
    incr_val = i_inst_bw ? 16'h0001 : 16'h0002;
    for (i = 0; i < 16; i++) begin
      if (i_inst_src[i]) begin
        exp_regs[i] = exp_regs[i] + incr_val;
        if (i == 1) exp_regs[i][0] = 0; // SP bit 0 mask
      end
    end
  endtask

  // Test: REQ_RESET
  task test_reset();
    // puc_asserted
    apply_reset();
    check_outputs("REQ_RESET puc_asserted", 16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // puc_with_dest_write - pc_sw is combinational, reflects reg_dest_val when inst_dest[0] is set
    apply_reset();
    set_inputs(16'h0008, 16'h0000, 0, 1, 16'h1234, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    puc = 1;
    wait_clk();
    puc = 0;
    // pc_sw should be 0 since inst_dest[0] is not set (inst_dest = 0x0008)
    check_outputs("REQ_RESET puc_with_dest_write", 16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // puc_with_sr_write
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    puc = 1;
    wait_clk();
    puc = 0;
    check_outputs("REQ_RESET puc_with_sr_write", 16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
  endtask

  // Test: REQ_DEST_REGISTER_WRITE
  task test_dest_write();
    logic [15:0] test_val;
    logic [15:0] one_hot;
    integer idx;
    // Test all registers with word and byte writes
    for (idx = 1; idx <= 15; idx++) begin
      one_hot = 16'h0001 << idx;
      // Word write
      apply_reset();
      test_val = 16'hA5A5;
      set_inputs(one_hot, 16'h0000, 0, 1, test_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      update_exp_after_write(one_hot, 0, test_val);
      check_outputs($sformatf("REQ_DEST_REGISTER_WRITE word_write_r%0d", idx), 
                    exp_regs[idx], 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
      
      // Byte write
      apply_reset();
      test_val = 16'hA5A5;
      set_inputs(one_hot, 16'h0000, 1, 1, test_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      update_exp_after_write(one_hot, 1, test_val);
      check_outputs($sformatf("REQ_DEST_REGISTER_WRITE byte_write_r%0d", idx), 
                    exp_regs[idx], 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    end
    
    // byte_write_nonzero_upper_byte
    apply_reset();
    set_inputs(16'h0008, 16'h0000, 1, 1, 16'hFFA5, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    update_exp_after_write(16'h0008, 1, 16'hFFA5);
    check_outputs("REQ_DEST_REGISTER_WRITE byte_write_nonzero_upper_byte", 
                  exp_regs[3], 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // odd_stack_pointer_destination
    apply_reset();
    set_inputs(16'h0002, 16'h0000, 0, 1, 16'hFFFF, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    update_exp_after_write(16'h0002, 0, 16'hFFFF);
    check_outputs("REQ_DEST_REGISTER_WRITE odd_stack_pointer_destination", 
                  exp_regs[1], 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
  endtask

  // Test: REQ_STACK_POINTER_WRITE
  task test_sp_write();
    // sp_write_active
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 1, 16'h1234, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[1] = 16'h1234;
    check_outputs("REQ_STACK_POINTER_WRITE sp_write_active", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // sp_write_odd_value
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 1, 16'h1235, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[1] = 16'h1234;
    check_outputs("REQ_STACK_POINTER_WRITE sp_write_odd_value", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // sp_write_with_increment
    apply_reset();
    set_inputs(16'h0000, 16'h0002, 0, 0, 16'h0000, 1, 16'h1234, 0, 0, 1, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[1] = 16'h1234;
    check_outputs("REQ_STACK_POINTER_WRITE sp_write_with_increment", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // destination_write_priority
    apply_reset();
    set_inputs(16'h0002, 16'h0000, 0, 1, 16'hABCD, 1, 16'h1234, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[1] = 16'hABCD;
    check_outputs("REQ_STACK_POINTER_WRITE destination_write_priority", 
                  16'hABCD, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
  endtask

  // Test: REQ_REGISTER_INCREMENT
  task test_increment();
    logic [15:0] init_val;
    logic [15:0] one_hot;
    integer idx;
    // Test all registers with word and byte increments
    for (idx = 1; idx <= 15; idx++) begin
      one_hot = 16'h0001 << idx;
      // Word increment
      apply_reset();
      init_val = 16'h0010;
      set_inputs(one_hot, 16'h0000, 0, 1, init_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      exp_regs[idx] = init_val;
      // Now increment
      set_inputs(16'h0000, one_hot, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 1, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      update_exp_after_incr(one_hot, 0);
      check_outputs($sformatf("REQ_REGISTER_INCREMENT word_increment_r%0d", idx), 
                    16'h0000, exp_regs[idx], 16'h0000, 0, 4'h0, 0, 0, 0, 0);
      
      // Byte increment
      apply_reset();
      init_val = 16'h0010;
      set_inputs(one_hot, 16'h0000, 0, 1, init_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      exp_regs[idx] = init_val;
      set_inputs(16'h0000, one_hot, 1, 0, 16'h0000, 0, 16'h0000, 0, 0, 1, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      update_exp_after_incr(one_hot, 1);
      check_outputs($sformatf("REQ_REGISTER_INCREMENT byte_increment_r%0d", idx), 
                    16'h0000, exp_regs[idx], 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    end
    
    // word_increment_wraparound
    apply_reset();
    set_inputs(16'h0008, 16'h0000, 0, 1, 16'hFFFE, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[3] = 16'hFFFE;
    set_inputs(16'h0000, 16'h0008, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 1, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    update_exp_after_incr(16'h0008, 0);
    check_outputs("REQ_REGISTER_INCREMENT word_increment_wraparound", 
                  16'h0000, exp_regs[3], 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // byte_increment_wraparound
    apply_reset();
    set_inputs(16'h0008, 16'h0000, 0, 1, 16'h00FF, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[3] = 16'h00FF;
    set_inputs(16'h0000, 16'h0008, 1, 0, 16'h0000, 0, 16'h0000, 0, 0, 1, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    update_exp_after_incr(16'h0008, 1);
    check_outputs("REQ_REGISTER_INCREMENT byte_increment_wraparound", 
                  16'h0000, exp_regs[3], 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // increment_with_sr_clr
    apply_reset();
    set_inputs(16'h0000, 16'h0004, 0, 0, 16'h0000, 0, 16'h0000, 0, 1, 1, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0002;
    check_outputs("REQ_REGISTER_INCREMENT increment_with_sr_clr", 
                  16'h0000, exp_regs[2], 16'h0000, 0, 4'h0, 0, 0, 0, 0);
  endtask

  // Test: REQ_STATUS_REGISTER_UPDATE
  task test_status_update();
    // sr_clear_active
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 1, 0, 0, 4'hF, 4'hF, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0000;
    check_outputs("REQ_STATUS_REGISTER_UPDATE sr_clear_active", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // sr_write_update
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h00FF, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h00FF;
    check_outputs("REQ_STATUS_REGISTER_UPDATE sr_write_update", 
                  16'h00FF, 16'h0000, 16'h0000, 0, 4'hF, 1, 1, 1, 1);
    
    // sr_retain_flags
    apply_reset();
    // Set initial SR value
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h00FF, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h00FF;
    // Now try to update with no write
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_STATUS_REGISTER_UPDATE sr_retain_flags", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'hF, 1, 1, 1, 1);
    
    // alu_flag_0_write_0
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h1, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_0_write_0", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // alu_flag_0_write_1
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h1, 4'h1, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0001;
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_0_write_1", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h1, 0, 0, 0, 0);
    
    // alu_flag_1_write_0
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h2, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_1_write_0", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // alu_flag_1_write_1
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h2, 4'h2, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0002;
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_1_write_1", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h2, 0, 0, 0, 0);
    
    // alu_flag_2_write_0
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h4, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_2_write_0", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // alu_flag_2_write_1
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h4, 4'h4, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0004;
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_2_write_1", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h4, 0, 0, 0, 0);
    
    // alu_flag_3_write_0
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h8, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_3_write_0", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // alu_flag_3_write_1
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h8, 4'h8, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0008;
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_flag_3_write_1", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h8, 0, 0, 0, 0);
    
    // alu_priority_over_sr_write
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h00FF, 0, 16'h0000, 1, 0, 0, 0, 4'h5, 4'h5, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0005;
    check_outputs("REQ_STATUS_REGISTER_UPDATE alu_priority_over_sr_write", 
                  16'h0005, 16'h0000, 16'h0000, 0, 4'h5, 0, 0, 0, 0);
  endtask

  // Test: REQ_STATUS_OUTPUTS
  task test_status_outputs();
    // status_flags_output
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h000F, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h000F;
    check_outputs("REQ_STATUS_OUTPUTS status_flags_output", 
                  16'h000F, 16'h0000, 16'h0000, 0, 4'hF, 0, 0, 0, 0);
    
    // gie_output_set
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0008, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0008;
    check_outputs("REQ_STATUS_OUTPUTS gie_output_set", 
                  16'h0008, 16'h0000, 16'h0000, 0, 4'h0, 0, 1, 0, 0);
    
    // cpuoff_output_set
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0010, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0010;
    check_outputs("REQ_STATUS_OUTPUTS cpuoff_output_set", 
                  16'h0010, 16'h0000, 16'h0000, 0, 4'h0, 1, 0, 0, 0);
    
    // oscoff_output_set
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0020, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0020;
    check_outputs("REQ_STATUS_OUTPUTS oscoff_output_set", 
                  16'h0020, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 1, 0);
    
    // scg1_output_set
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0080, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0080;
    check_outputs("REQ_STATUS_OUTPUTS scg1_output_set", 
                  16'h0080, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 1);
    
    // gie_output_clear
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0000;
    check_outputs("REQ_STATUS_OUTPUTS gie_output_clear", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // cpuoff_output_clear
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0000;
    check_outputs("REQ_STATUS_OUTPUTS cpuoff_output_clear", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // oscoff_output_clear
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0000;
    check_outputs("REQ_STATUS_OUTPUTS oscoff_output_clear", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // scg1_output_clear
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0000;
    check_outputs("REQ_STATUS_OUTPUTS scg1_output_clear", 
                  16'h0000, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // cpuoff_immediate_write
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0010, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h0010;
    check_outputs("REQ_STATUS_OUTPUTS cpuoff_immediate_write", 
                  16'h0010, 16'h0000, 16'h0000, 0, 4'h0, 1, 0, 0, 0);
  endtask

  // Test: REQ_SOURCE_READ
  task test_source_read();
    logic [15:0] test_val;
    logic [15:0] one_hot;
    integer idx;
    // read_r0
    apply_reset();
    set_inputs(16'h0000, 16'h0001, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h1234);
    wait_clk();
    check_outputs("REQ_SOURCE_READ read_r0", 
                  16'h0000, 16'h1234, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // read_r2
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h00FF, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h00FF;
    set_inputs(16'h0000, 16'h0004, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_SOURCE_READ read_r2", 
                  16'h0000, 16'h00FF, 16'h0000, 0, 4'hF, 1, 1, 1, 1);
    
    // read_r15
    apply_reset();
    test_val = 16'hABCD;
    set_inputs(16'h8000, 16'h0000, 0, 1, test_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[15] = test_val;
    set_inputs(16'h0000, 16'h8000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_SOURCE_READ read_r15", 
                  16'h0000, test_val, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // read_with_sr_clr
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h00FF, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h00FF;
    set_inputs(16'h0000, 16'h0008, 0, 0, 16'h0000, 0, 16'h0000, 0, 1, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_SOURCE_READ read_with_sr_clr", 
                  16'h0000, 16'h00FF, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // Test remaining registers
    for (idx = 1; idx <= 14; idx++) begin
      if (idx == 2) continue;
      one_hot = 16'h0001 << idx;
      apply_reset();
      test_val = 16'h1234 + idx;
      set_inputs(one_hot, 16'h0000, 0, 1, test_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      exp_regs[idx] = test_val;
      set_inputs(16'h0000, one_hot, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      check_outputs($sformatf("REQ_SOURCE_READ read_r%0d", idx), 
                    16'h0000, test_val, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    end
  endtask

  // Test: REQ_DESTINATION_READ
  task test_dest_read();
    logic [15:0] test_val;
    logic [15:0] one_hot;
    integer idx;
    // read_dest_r0
    apply_reset();
    set_inputs(16'h0001, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h1234);
    wait_clk();
    check_outputs("REQ_DESTINATION_READ read_dest_r0", 
                  16'h1234, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // read_dest_r2
    apply_reset();
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h00FF, 0, 16'h0000, 1, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[2] = 16'h00FF;
    set_inputs(16'h0004, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_DESTINATION_READ read_dest_r2", 
                  16'h00FF, 16'h0000, 16'h0000, 0, 4'hF, 1, 1, 1, 1);
    
    // read_dest_r15
    apply_reset();
    test_val = 16'hABCD;
    set_inputs(16'h8000, 16'h0000, 0, 1, test_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    exp_regs[15] = test_val;
    set_inputs(16'h8000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_DESTINATION_READ read_dest_r15", 
                  test_val, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    
    // Test remaining registers
    for (idx = 1; idx <= 14; idx++) begin
      if (idx == 2) continue;
      one_hot = 16'h0001 << idx;
      apply_reset();
      test_val = 16'h1234 + idx;
      set_inputs(one_hot, 16'h0000, 0, 1, test_val, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      exp_regs[idx] = test_val;
      set_inputs(one_hot, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
      wait_clk();
      check_outputs($sformatf("REQ_DESTINATION_READ read_dest_r%0d", idx), 
                    test_val, 16'h0000, 16'h0000, 0, 4'h0, 0, 0, 0, 0);
    end
  endtask

  // Test: REQ_PC_SWITCH
  task test_pc_switch();
    // pc_write_active
    apply_reset();
    set_inputs(16'h0001, 16'h0000, 0, 1, 16'h1234, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_PC_SWITCH pc_write_active", 
                  16'h1234, 16'h0000, 16'h1234, 1, 4'h0, 0, 0, 0, 0);
    
    // pc_call_active
    apply_reset();
    set_inputs(16'h0000, 16'h0000, 0, 0, 16'h0000, 0, 16'h0000, 0, 0, 0, 1, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_PC_SWITCH pc_call_active", 
                  16'h0000, 16'h0000, 16'h0000, 1, 4'h0, 0, 0, 0, 0);
    
    // pc_write_byte_mode
    apply_reset();
    set_inputs(16'h0001, 16'h0000, 1, 1, 16'hFFA5, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_PC_SWITCH pc_write_byte_mode", 
                  16'h00A5, 16'h0000, 16'h00A5, 1, 4'h0, 0, 0, 0, 0);
    
    // pc_write_word_mode
    apply_reset();
    set_inputs(16'h0001, 16'h0000, 0, 1, 16'hA5A5, 0, 16'h0000, 0, 0, 0, 0, 4'h0, 4'h0, 16'h0000);
    wait_clk();
    check_outputs("REQ_PC_SWITCH pc_write_word_mode", 
                  16'hA5A5, 16'h0000, 16'hA5A5, 1, 4'h0, 0, 0, 0, 0);
  endtask

  // Main test sequence
  initial begin
    test_reset();
    test_dest_write();
    test_sp_write();
    test_increment();
    test_status_update();
    test_status_outputs();
    test_source_read();
    test_dest_read();
    test_pc_switch();
    
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
