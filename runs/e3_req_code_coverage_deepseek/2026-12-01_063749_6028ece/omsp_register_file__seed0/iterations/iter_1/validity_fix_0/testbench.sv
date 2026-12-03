module tb_omsp_register_file;

// DUT interface signals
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

// Clock generation
initial mclk = 0;
always #5 mclk = ~mclk;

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

// Testbench state
logic [15:0] expected_regs [0:15];
logic [15:0] expected_pc;
logic [3:0]  expected_status;
logic        expected_cpuoff, expected_gie, expected_oscoff, expected_scg1;

// Helper task: apply reset
task apply_reset();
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
    puc = 0;
    @(negedge mclk);
endtask

// Helper task: wait for clock edge
task wait_clk();
    @(negedge mclk);
endtask

// Helper task: write to destination register
task write_dest(input [15:0] dest_sel, input [15:0] value, input bw);
    @(negedge mclk);
    inst_dest = dest_sel;
    reg_dest_val = value;
    reg_dest_wr = 1;
    inst_bw = bw;
    wait_clk();
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
endtask

// Helper task: write to stack pointer
task write_sp(input [15:0] value);
    @(negedge mclk);
    reg_sp_val = value;
    reg_sp_wr = 1;
    wait_clk();
    reg_sp_wr = 0;
endtask

// Helper task: increment source register
task incr_src(input [15:0] src_sel, input bw);
    @(negedge mclk);
    inst_src = src_sel;
    reg_incr = 1;
    inst_bw = bw;
    wait_clk();
    reg_incr = 0;
    inst_src = 16'h0000;
    inst_bw = 0;
endtask

// Helper task: write status register
task write_sr(input [15:0] value);
    @(negedge mclk);
    reg_dest_val = value;
    reg_dest_wr = 1;
    inst_dest = 16'h0004;
    reg_sr_wr = 1;
    wait_clk();
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
endtask

// Helper task: clear status register
task clear_sr();
    @(negedge mclk);
    reg_sr_clr = 1;
    wait_clk();
    reg_sr_clr = 0;
endtask

// Helper task: check outputs
task check_outputs(input string test_name, input [15:0] exp_dest, input [15:0] exp_src);
    if (reg_dest !== exp_dest) begin
        $fatal(1, "FAIL [%s]: reg_dest mismatch. Expected %04h, got %04h", test_name, exp_dest, reg_dest);
    end
    if (reg_src !== exp_src) begin
        $fatal(1, "FAIL [%s]: reg_src mismatch. Expected %04h, got %04h", test_name, exp_src, reg_src);
    end
endtask

// Test: REQ_RESET
task test_reset();
    static string test_name = "REQ_RESET";
    // Scenario: puc_asserted
    apply_reset();
    expected_regs[1] = 16'h0000;
    expected_regs[2] = 16'h0000;
    expected_regs[3] = 16'h0000;
    expected_regs[4] = 16'h0000;
    expected_regs[5] = 16'h0000;
    expected_regs[6] = 16'h0000;
    expected_regs[7] = 16'h0000;
    expected_regs[8] = 16'h0000;
    expected_regs[9] = 16'h0000;
    expected_regs[10] = 16'h0000;
    expected_regs[11] = 16'h0000;
    expected_regs[12] = 16'h0000;
    expected_regs[13] = 16'h0000;
    expected_regs[14] = 16'h0000;
    expected_regs[15] = 16'h0000;
    expected_status = 4'h0;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
    
    // Check all registers via source read
    for (int i = 1; i <= 15; i++) begin
        @(negedge mclk);
        inst_src = 16'h0001 << i;
        wait_clk();
        if (reg_src !== 16'h0000) begin
            $fatal(1, "FAIL [%s]: Register r%d not reset to zero. Got %04h", test_name, i, reg_src);
        end
        inst_src = 16'h0000;
    end
    
    // Check status outputs
    if (status !== 4'h0) $fatal(1, "FAIL [%s]: status not zero after reset", test_name);
    if (cpuoff !== 0) $fatal(1, "FAIL [%s]: cpuoff not zero after reset", test_name);
    if (gie !== 0) $fatal(1, "FAIL [%s]: gie not zero after reset", test_name);
    if (oscoff !== 0) $fatal(1, "FAIL [%s]: oscoff not zero after reset", test_name);
    if (scg1 !== 0) $fatal(1, "FAIL [%s]: scg1 not zero after reset", test_name);
    
    // Scenario: puc_with_dest_write
    @(negedge mclk);
    puc = 1;
    reg_dest_wr = 1;
    inst_dest = 16'h0008;
    reg_dest_val = 16'h1234;
    wait_clk();
    puc = 0;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    // Check r3 still zero
    @(negedge mclk);
    inst_src = 16'h0008;
    wait_clk();
    if (reg_src !== 16'h0000) $fatal(1, "FAIL [%s]: puc_with_dest_write - r3 not reset", test_name);
    inst_src = 16'h0000;
    
    // Scenario: puc_with_sr_write
    @(negedge mclk);
    puc = 1;
    reg_sr_wr = 1;
    reg_dest_val = 16'h00FF;
    inst_dest = 16'h0004;
    wait_clk();
    puc = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    // Check status register zero
    @(negedge mclk);
    inst_src = 16'h0004;
    wait_clk();
    if (reg_src !== 16'h0000) $fatal(1, "FAIL [%s]: puc_with_sr_write - r2 not reset", test_name);
    inst_src = 16'h0000;
endtask

// Test: REQ_DEST_REGISTER_WRITE
task test_dest_register_write();
    static string test_name = "REQ_DEST_REGISTER_WRITE";
    apply_reset();
    
    // Test all registers with word and byte writes
    for (int i = 1; i <= 15; i++) begin
        // Word write
        write_dest(16'h0001 << i, 16'hABCD, 0);
        expected_regs[i] = 16'hABCD;
        // Check via source read
        @(negedge mclk);
        inst_src = 16'h0001 << i;
        wait_clk();
        if (reg_src !== expected_regs[i]) begin
            $fatal(1, "FAIL [%s]: word_write_r%d - Expected %04h, got %04h", test_name, i, expected_regs[i], reg_src);
        end
        inst_src = 16'h0000;
        
        // Byte write
        write_dest(16'h0001 << i, 16'h00FF, 1);
        expected_regs[i] = 16'h00FF;
        @(negedge mclk);
        inst_src = 16'h0001 << i;
        wait_clk();
        if (reg_src !== expected_regs[i]) begin
            $fatal(1, "FAIL [%s]: byte_write_r%d - Expected %04h, got %04h", test_name, i, expected_regs[i], reg_src);
        end
        inst_src = 16'h0000;
    end
    
    // Test byte write with nonzero upper byte
    write_dest(16'h0008, 16'hAB12, 1);
    expected_regs[3] = 16'h0012;
    @(negedge mclk);
    inst_src = 16'h0008;
    wait_clk();
    if (reg_src !== 16'h0012) $fatal(1, "FAIL [%s]: byte_write_nonzero_upper_byte - Expected 0012, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // Test odd stack pointer destination
    write_dest(16'h0002, 16'h0003, 0);
    expected_regs[1] = 16'h0002;
    @(negedge mclk);
    inst_src = 16'h0002;
    wait_clk();
    if (reg_src !== 16'h0002) $fatal(1, "FAIL [%s]: odd_stack_pointer_destination - Expected 0002, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
endtask

// Test: REQ_STACK_POINTER_WRITE
task test_stack_pointer_write();
    static string test_name = "REQ_STACK_POINTER_WRITE";
    apply_reset();
    
    // sp_write_active
    write_sp(16'h1234);
    expected_regs[1] = 16'h1234;
    @(negedge mclk);
    inst_src = 16'h0002;
    wait_clk();
    if (reg_src !== 16'h1234) $fatal(1, "FAIL [%s]: sp_write_active - Expected 1234, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // sp_write_odd_value
    write_sp(16'h1235);
    expected_regs[1] = 16'h1234;
    @(negedge mclk);
    inst_src = 16'h0002;
    wait_clk();
    if (reg_src !== 16'h1234) $fatal(1, "FAIL [%s]: sp_write_odd_value - Expected 1234, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // sp_write_with_increment
    @(negedge mclk);
    reg_sp_val = 16'h2000;
    reg_sp_wr = 1;
    inst_src = 16'h0002;
    reg_incr = 1;
    inst_bw = 0;
    wait_clk();
    reg_sp_wr = 0;
    reg_incr = 0;
    inst_src = 16'h0000;
    expected_regs[1] = 16'h2000;
    @(negedge mclk);
    inst_src = 16'h0002;
    wait_clk();
    if (reg_src !== 16'h2000) $fatal(1, "FAIL [%s]: sp_write_with_increment - Expected 2000, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // destination_write_priority
    write_dest(16'h0002, 16'h3000, 0);
    expected_regs[1] = 16'h3000;
    @(negedge mclk);
    inst_src = 16'h0002;
    wait_clk();
    if (reg_src !== 16'h3000) $fatal(1, "FAIL [%s]: destination_write_priority - Expected 3000, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
endtask

// Test: REQ_REGISTER_INCREMENT
task test_register_increment();
    static string test_name = "REQ_REGISTER_INCREMENT";
    apply_reset();
    
    // Test increment for all registers
    for (int i = 1; i <= 15; i++) begin
        // Word increment
        write_dest(16'h0001 << i, 16'h0002, 0);
        expected_regs[i] = 16'h0002;
        incr_src(16'h0001 << i, 0);
        expected_regs[i] = 16'h0004;
        @(negedge mclk);
        inst_src = 16'h0001 << i;
        wait_clk();
        if (reg_src !== expected_regs[i]) begin
            $fatal(1, "FAIL [%s]: word_increment_r%d - Expected %04h, got %04h", test_name, i, expected_regs[i], reg_src);
        end
        inst_src = 16'h0000;
        
        // Byte increment
        write_dest(16'h0001 << i, 16'h0002, 0);
        expected_regs[i] = 16'h0002;
        incr_src(16'h0001 << i, 1);
        expected_regs[i] = 16'h0003;
        @(negedge mclk);
        inst_src = 16'h0001 << i;
        wait_clk();
        if (reg_src !== expected_regs[i]) begin
            $fatal(1, "FAIL [%s]: byte_increment_r%d - Expected %04h, got %04h", test_name, i, expected_regs[i], reg_src);
        end
        inst_src = 16'h0000;
    end
    
    // Word increment wraparound
    write_dest(16'h0008, 16'hFFFE, 0);
    expected_regs[3] = 16'hFFFE;
    incr_src(16'h0008, 0);
    expected_regs[3] = 16'h0000;
    @(negedge mclk);
    inst_src = 16'h0008;
    wait_clk();
    if (reg_src !== 16'h0000) $fatal(1, "FAIL [%s]: word_increment_wraparound - Expected 0000, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // Byte increment wraparound
    write_dest(16'h0008, 16'h00FF, 0);
    expected_regs[3] = 16'h00FF;
    incr_src(16'h0008, 1);
    expected_regs[3] = 16'h0000;
    @(negedge mclk);
    inst_src = 16'h0008;
    wait_clk();
    if (reg_src !== 16'h0000) $fatal(1, "FAIL [%s]: byte_increment_wraparound - Expected 0000, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // increment_with_sr_clr
    write_dest(16'h0008, 16'h0005, 0);
    expected_regs[3] = 16'h0005;
    @(negedge mclk);
    inst_src = 16'h0008;
    reg_incr = 1;
    reg_sr_clr = 1;
    inst_bw = 0;
    wait_clk();
    reg_incr = 0;
    reg_sr_clr = 0;
    inst_src = 16'h0000;
    expected_regs[3] = 16'h0007;
    @(negedge mclk);
    inst_src = 16'h0008;
    wait_clk();
    if (reg_src !== 16'h0007) $fatal(1, "FAIL [%s]: increment_with_sr_clr - Expected 0007, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
endtask

// Test: REQ_STATUS_REGISTER_UPDATE
task test_status_register_update();
    static string test_name = "REQ_STATUS_REGISTER_UPDATE";
    apply_reset();
    
    // sr_clear_active
    write_sr(16'h00FF);
    clear_sr();
    expected_status = 4'h0;
    if (status !== 4'h0) $fatal(1, "FAIL [%s]: sr_clear_active - status not cleared", test_name);
    
    // sr_write_update
    write_sr(16'h00A5);
    expected_status = 4'h5;
    if (status !== 4'h5) $fatal(1, "FAIL [%s]: sr_write_update - Expected 5, got %h", test_name, status);
    
    // sr_retain_flags
    write_sr(16'h000F);
    @(negedge mclk);
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
    wait_clk();
    if (status !== 4'hF) $fatal(1, "FAIL [%s]: sr_retain_flags - Expected F, got %h", test_name, status);
    
    // alu_flag_0_write_0
    write_sr(16'h0000);
    @(negedge mclk);
    alu_stat = 4'h1;
    alu_stat_wr = 4'h0;
    wait_clk();
    if (status[0] !== 0) $fatal(1, "FAIL [%s]: alu_flag_0_write_0 - Expected 0, got %h", test_name, status[0]);
    
    // alu_flag_0_write_1
    @(negedge mclk);
    alu_stat = 4'h1;
    alu_stat_wr = 4'h1;
    wait_clk();
    if (status[0] !== 1) $fatal(1, "FAIL [%s]: alu_flag_0_write_1 - Expected 1, got %h", test_name, status[0]);
    
    // alu_flag_1_write_0
    @(negedge mclk);
    alu_stat = 4'h2;
    alu_stat_wr = 4'h0;
    wait_clk();
    if (status[1] !== 0) $fatal(1, "FAIL [%s]: alu_flag_1_write_0 - Expected 0, got %h", test_name, status[1]);
    
    // alu_flag_1_write_1
    @(negedge mclk);
    alu_stat = 4'h2;
    alu_stat_wr = 4'h2;
    wait_clk();
    if (status[1] !== 1) $fatal(1, "FAIL [%s]: alu_flag_1_write_1 - Expected 1, got %h", test_name, status[1]);
    
    // alu_flag_2_write_0
    @(negedge mclk);
    alu_stat = 4'h4;
    alu_stat_wr = 4'h0;
    wait_clk();
    if (status[2] !== 0) $fatal(1, "FAIL [%s]: alu_flag_2_write_0 - Expected 0, got %h", test_name, status[2]);
    
    // alu_flag_2_write_1
    @(negedge mclk);
    alu_stat = 4'h4;
    alu_stat_wr = 4'h4;
    wait_clk();
    if (status[2] !== 1) $fatal(1, "FAIL [%s]: alu_flag_2_write_1 - Expected 1, got %h", test_name, status[2]);
    
    // alu_flag_3_write_0
    @(negedge mclk);
    alu_stat = 4'h8;
    alu_stat_wr = 4'h0;
    wait_clk();
    if (status[3] !== 0) $fatal(1, "FAIL [%s]: alu_flag_3_write_0 - Expected 0, got %h", test_name, status[3]);
    
    // alu_flag_3_write_1
    @(negedge mclk);
    alu_stat = 4'h8;
    alu_stat_wr = 4'h8;
    wait_clk();
    if (status[3] !== 1) $fatal(1, "FAIL [%s]: alu_flag_3_write_1 - Expected 1, got %h", test_name, status[3]);
    
    // alu_priority_over_sr_write
    @(negedge mclk);
    alu_stat = 4'hA;
    alu_stat_wr = 4'hF;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 1;
    inst_dest = 16'h0004;
    reg_sr_wr = 1;
    wait_clk();
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    if (status !== 4'hA) $fatal(1, "FAIL [%s]: alu_priority_over_sr_write - Expected A, got %h", test_name, status);
    
    alu_stat = 4'h0;
    alu_stat_wr = 4'h0;
endtask

// Test: REQ_STATUS_OUTPUTS
task test_status_outputs();
    static string test_name = "REQ_STATUS_OUTPUTS";
    apply_reset();
    
    // status_flags_output
    write_sr(16'h000F);
    if (status !== 4'hF) $fatal(1, "FAIL [%s]: status_flags_output - Expected F, got %h", test_name, status);
    
    // gie_output_set
    write_sr(16'h0008);
    if (gie !== 1) $fatal(1, "FAIL [%s]: gie_output_set - Expected 1, got %h", test_name, gie);
    
    // cpuoff_output_set
    write_sr(16'h0010);
    if (cpuoff !== 1) $fatal(1, "FAIL [%s]: cpuoff_output_set - Expected 1, got %h", test_name, cpuoff);
    
    // oscoff_output_set
    write_sr(16'h0020);
    if (oscoff !== 1) $fatal(1, "FAIL [%s]: oscoff_output_set - Expected 1, got %h", test_name, oscoff);
    
    // scg1_output_set
    write_sr(16'h0080);
    if (scg1 !== 1) $fatal(1, "FAIL [%s]: scg1_output_set - Expected 1, got %h", test_name, scg1);
    
    // gie_output_clear
    write_sr(16'h0000);
    if (gie !== 0) $fatal(1, "FAIL [%s]: gie_output_clear - Expected 0, got %h", test_name, gie);
    
    // cpuoff_output_clear
    if (cpuoff !== 0) $fatal(1, "FAIL [%s]: cpuoff_output_clear - Expected 0, got %h", test_name, cpuoff);
    
    // oscoff_output_clear
    if (oscoff !== 0) $fatal(1, "FAIL [%s]: oscoff_output_clear - Expected 0, got %h", test_name, oscoff);
    
    // scg1_output_clear
    if (scg1 !== 0) $fatal(1, "FAIL [%s]: scg1_output_clear - Expected 0, got %h", test_name, scg1);
    
    // cpuoff_immediate_write
    @(negedge mclk);
    reg_dest_val = 16'h0010;
    reg_dest_wr = 1;
    inst_dest = 16'h0004;
    reg_sr_wr = 1;
    wait_clk();
    reg_dest_wr = 0;
    reg_sr_wr = 0;
    inst_dest = 16'h0000;
    if (cpuoff !== 1) $fatal(1, "FAIL [%s]: cpuoff_immediate_write - Expected 1, got %h", test_name, cpuoff);
endtask

// Test: REQ_SOURCE_READ
task test_source_read();
    static string test_name = "REQ_SOURCE_READ";
    apply_reset();
    
    // read_r0
    pc = 16'h1234;
    @(negedge mclk);
    inst_src = 16'h0001;
    wait_clk();
    if (reg_src !== 16'h1234) $fatal(1, "FAIL [%s]: read_r0 - Expected 1234, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // read_r2
    write_sr(16'h00A5);
    @(negedge mclk);
    inst_src = 16'h0004;
    wait_clk();
    if (reg_src !== 16'h00A5) $fatal(1, "FAIL [%s]: read_r2 - Expected 00A5, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // read_r15
    write_dest(16'h8000, 16'hBEEF, 0);
    @(negedge mclk);
    inst_src = 16'h8000;
    wait_clk();
    if (reg_src !== 16'hBEEF) $fatal(1, "FAIL [%s]: read_r15 - Expected BEEF, got %04h", test_name, reg_src);
    inst_src = 16'h0000;
    
    // read_with_sr_clr
    write_sr(16'h00FF);
    @(negedge mclk);
    inst_src = 16'h0008;
    reg_sr_clr = 1;
    wait_clk();
    reg_sr_clr = 0;
    inst_src = 16'h0000;
    // Should have read r2 (cleared)
    if (reg_src !== 16'h0000) $fatal(1, "FAIL [%s]: read_with_sr_clr - Expected 0000, got %04h", test_name, reg_src);
    
    // Read remaining registers
    for (int i = 1; i <= 14; i++) begin
        if (i == 2) continue; // r2 already tested
        write_dest(16'h0001 << i, 16'h1000 + i, 0);
        @(negedge mclk);
        inst_src = 16'h0001 << i;
        wait_clk();
        if (reg_src !== (16'h1000 + i)) begin
            $fatal(1, "FAIL [%s]: read_r%d - Expected %04h, got %04h", test_name, i, 16'h1000+i, reg_src);
        end
        inst_src = 16'h0000;
    end
endtask

// Test: REQ_DESTINATION_READ
task test_destination_read();
    static string test_name = "REQ_DESTINATION_READ";
    apply_reset();
    
    // read_dest_r0
    pc = 16'h5678;
    @(negedge mclk);
    inst_dest = 16'h0001;
    wait_clk();
    if (reg_dest !== 16'h5678) $fatal(1, "FAIL [%s]: read_dest_r0 - Expected 5678, got %04h", test_name, reg_dest);
    inst_dest = 16'h0000;
    
    // read_dest_r2
    write_sr(16'h00A5);
    @(negedge mclk);
    inst_dest = 16'h0004;
    wait_clk();
    if (reg_dest !== 16'h00A5) $fatal(1, "FAIL [%s]: read_dest_r2 - Expected 00A5, got %04h", test_name, reg_dest);
    inst_dest = 16'h0000;
    
    // read_dest_r15
    write_dest(16'h8000, 16'hCAFE, 0);
    @(negedge mclk);
    inst_dest = 16'h8000;
    wait_clk();
    if (reg_dest !== 16'hCAFE) $fatal(1, "FAIL [%s]: read_dest_r15 - Expected CAFE, got %04h", test_name, reg_dest);
    inst_dest = 16'h0000;
    
    // Read remaining registers
    for (int i = 1; i <= 14; i++) begin
        if (i == 2) continue; // r2 already tested
        write_dest(16'h0001 << i, 16'h2000 + i, 0);
        @(negedge mclk);
        inst_dest = 16'h0001 << i;
        wait_clk();
        if (reg_dest !== (16'h2000 + i)) begin
            $fatal(1, "FAIL [%s]: read_dest_r%d - Expected %04h, got %04h", test_name, i, 16'h2000+i, reg_dest);
        end
        inst_dest = 16'h0000;
    end
endtask

// Test: REQ_PC_SWITCH
task test_pc_switch();
    static string test_name = "REQ_PC_SWITCH";
    apply_reset();
    
    // pc_write_active
    @(negedge mclk);
    inst_dest = 16'h0001;
    reg_dest_val = 16'h1234;
    reg_dest_wr = 1;
    inst_bw = 0;
    wait_clk();
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    if (pc_sw_wr !== 1) $fatal(1, "FAIL [%s]: pc_write_active - pc_sw_wr not asserted", test_name);
    if (pc_sw !== 16'h1234) $fatal(1, "FAIL [%s]: pc_write_active - Expected 1234, got %04h", test_name, pc_sw);
    
    // pc_call_active
    @(negedge mclk);
    reg_pc_call = 1;
    reg_dest_val = 16'hABCD;
    wait_clk();
    reg_pc_call = 0;
    if (pc_sw_wr !== 1) $fatal(1, "FAIL [%s]: pc_call_active - pc_sw_wr not asserted", test_name);
    if (pc_sw !== 16'hABCD) $fatal(1, "FAIL [%s]: pc_call_active - Expected ABCD, got %04h", test_name, pc_sw);
    
    // pc_write_byte_mode
    @(negedge mclk);
    inst_dest = 16'h0001;
    reg_dest_val = 16'h00FF;
    reg_dest_wr = 1;
    inst_bw = 1;
    wait_clk();
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    if (pc_sw_wr !== 1) $fatal(1, "FAIL [%s]: pc_write_byte_mode - pc_sw_wr not asserted", test_name);
    if (pc_sw !== 16'h00FF) $fatal(1, "FAIL [%s]: pc_write_byte_mode - Expected 00FF, got %04h", test_name, pc_sw);
    
    // pc_write_word_mode
    @(negedge mclk);
    inst_dest = 16'h0001;
    reg_dest_val = 16'hFFFF;
    reg_dest_wr = 1;
    inst_bw = 0;
    wait_clk();
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    if (pc_sw_wr !== 1) $fatal(1, "FAIL [%s]: pc_write_word_mode - pc_sw_wr not asserted", test_name);
    if (pc_sw !== 16'hFFFF) $fatal(1, "FAIL [%s]: pc_write_word_mode - Expected FFFF, got %04h", test_name, pc_sw);
endtask

// Main test sequence
initial begin
    // Initialize all signals
    puc = 0;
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
    
    // Run all tests
    test_reset();
    test_dest_register_write();
    test_stack_pointer_write();
    test_register_increment();
    test_status_register_update();
    test_status_outputs();
    test_source_read();
    test_destination_read();
    test_pc_switch();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
