`timescale 1ns/1ps

module tb_omsp_register_file;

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

// Expected values
logic [15:0] expected_regs [0:15];
logic [15:0] expected_pc;
logic [3:0]  expected_status;
logic        expected_cpuoff, expected_gie, expected_oscoff, expected_scg1;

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

// Initialize all signals
task init_signals();
    alu_stat = 4'b0;
    alu_stat_wr = 4'b0;
    inst_bw = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    pc = 16'h0000;
    puc = 0;
    reg_dest_val = 16'h0000;
    reg_dest_wr = 0;
    reg_pc_call = 0;
    reg_sp_val = 16'h0000;
    reg_sp_wr = 0;
    reg_sr_wr = 0;
    reg_sr_clr = 0;
    reg_incr = 0;
endtask

// Reset task
task reset_dut();
    puc = 1;
    @(negedge mclk);
    @(negedge mclk);
    puc = 0;
    @(negedge mclk);
    // Initialize expected values
    for (int i = 0; i < 16; i++) expected_regs[i] = 16'h0000;
    expected_pc = 16'h0000;
    expected_status = 4'b0000;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
endtask

// Check outputs task
task check_outputs(string test_name);
    // Check status register outputs
    if (status !== expected_status) begin
        $fatal(1, "FAIL: %s - status mismatch. Expected %04b, got %04b", test_name, expected_status, status);
    end
    if (cpuoff !== expected_cpuoff) begin
        $fatal(1, "FAIL: %s - cpuoff mismatch. Expected %b, got %b", test_name, expected_cpuoff, cpuoff);
    end
    if (gie !== expected_gie) begin
        $fatal(1, "FAIL: %s - gie mismatch. Expected %b, got %b", test_name, expected_gie, gie);
    end
    if (oscoff !== expected_oscoff) begin
        $fatal(1, "FAIL: %s - oscoff mismatch. Expected %b, got %b", test_name, expected_oscoff, oscoff);
    end
    if (scg1 !== expected_scg1) begin
        $fatal(1, "FAIL: %s - scg1 mismatch. Expected %b, got %b", test_name, expected_scg1, scg1);
    end
endtask

// Update expected status register values
task update_expected_status();
    expected_status = expected_regs[2][3:0];
    expected_cpuoff = expected_regs[2][4];
    expected_gie = expected_regs[2][5];
    expected_oscoff = expected_regs[2][6];
    expected_scg1 = expected_regs[2][7];
endtask

// Write to general purpose register task
task write_register(input int reg_num, input [15:0] value, input logic bw);
    @(negedge mclk);
    inst_dest = 16'h0001 << reg_num;
    reg_dest_val = value;
    reg_dest_wr = 1;
    inst_bw = bw;
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    inst_bw = 0;
    // Update expected
    if (bw) begin
        expected_regs[reg_num] = {8'h00, value[7:0]};
    end else begin
        expected_regs[reg_num] = value;
    end
    // Special handling for status register
    if (reg_num == 2) begin
        update_expected_status();
    end
endtask

// Write to status register using reg_sr_wr
task write_status_register(input [15:0] value, input logic bw);
    @(negedge mclk);
    reg_dest_val = value;
    reg_sr_wr = 1;
    inst_bw = bw;
    @(negedge mclk);
    reg_sr_wr = 0;
    inst_bw = 0;
    // Update expected - only bits [7:0] are writable via reg_sr_wr
    if (bw) begin
        expected_regs[2] = {8'h00, value[7:0]};
    end else begin
        expected_regs[2] = {8'h00, value[7:0]};
    end
    update_expected_status();
endtask

// Read register check task
task check_read_registers(input int dest_reg, input int src_reg, input string test_name);
    @(negedge mclk);
    inst_dest = 16'h0001 << dest_reg;
    inst_src = 16'h0001 << src_reg;
    @(negedge mclk);
    if (reg_dest !== expected_regs[dest_reg]) begin
        $fatal(1, "FAIL: %s - reg_dest mismatch for R%d. Expected %04h, got %04h", 
               test_name, dest_reg, expected_regs[dest_reg], reg_dest);
    end
    if (reg_src !== expected_regs[src_reg]) begin
        $fatal(1, "FAIL: %s - reg_src mismatch for R%d. Expected %04h, got %04h", 
               test_name, src_reg, expected_regs[src_reg], reg_src);
    end
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
endtask

// Increment test task
task test_increment(input int reg_num, input logic bw);
    logic [15:0] incr_val;
    @(negedge mclk);
    inst_src = 16'h0001 << reg_num;
    reg_incr = 1;
    inst_bw = bw;
    @(negedge mclk);
    reg_incr = 0;
    inst_src = 16'h0000;
    inst_bw = 0;
    // Update expected - increment does NOT truncate for byte mode
    if (bw) begin
        incr_val = expected_regs[reg_num] + 1;
        expected_regs[reg_num] = incr_val;  // Full 16-bit result
    end else begin
        expected_regs[reg_num] = expected_regs[reg_num] + 2;
    end
endtask

// Main test sequence
initial begin
    init_signals();
    reset_dut();
    
    // Test 1: Reset values
    @(negedge mclk);
    check_outputs("Reset");
    if (pc_sw !== 16'h0000) $fatal(1, "FAIL: Reset - pc_sw mismatch");
    if (pc_sw_wr !== 0) $fatal(1, "FAIL: Reset - pc_sw_wr mismatch");
    
    // Test 2: Write to general purpose registers (word)
    write_register(3, 16'h1234, 0);
    write_register(4, 16'hABCD, 0);
    write_register(5, 16'hFFFF, 0);
    check_read_registers(3, 4, "Word write");
    
    // Test 3: Write to general purpose registers (byte)
    write_register(6, 16'h00FF, 1);
    write_register(7, 16'hFF00, 1);
    check_read_registers(6, 7, "Byte write");
    
    // Test 4: Increment operations
    test_increment(3, 0);  // Word increment by 2
    test_increment(6, 1);  // Byte increment by 1
    check_read_registers(3, 6, "Increment");
    
    // Test 5: Status register write using reg_sr_wr
    // Only bits [7:0] are writable via reg_sr_wr
    write_status_register(16'h00F0, 0);  // Set status bits and control bits
    check_outputs("Status write");
    
    // Test 6: ALU status update
    @(negedge mclk);
    alu_stat = 4'b1010;  // C=0, Z=1, N=0, V=1
    alu_stat_wr = 4'b1111;
    reg_sr_wr = 1;
    @(negedge mclk);
    reg_sr_wr = 0;
    alu_stat_wr = 4'b0000;
    expected_status = 4'b1010;
    expected_regs[2][3:0] = 4'b1010;
    check_outputs("ALU status update");
    
    // Test 7: Selective ALU status update
    @(negedge mclk);
    alu_stat = 4'b0101;  // C=1, Z=0, N=1, V=0
    alu_stat_wr = 4'b1010;  // Only update Z and V
    reg_sr_wr = 1;
    @(negedge mclk);
    reg_sr_wr = 0;
    alu_stat_wr = 4'b0000;
    expected_status = 4'b1110;  // C=1 (old), Z=0 (new), N=1 (old), V=0 (new)
    expected_regs[2][3:0] = 4'b1110;
    check_outputs("Selective ALU status update");
    
    // Test 8: Status register clear
    @(negedge mclk);
    reg_sr_clr = 1;
    @(negedge mclk);
    reg_sr_clr = 0;
    expected_status = 4'b0000;
    expected_regs[2][3:0] = 4'b0000;
    expected_cpuoff = 0;
    expected_gie = 0;
    expected_oscoff = 0;
    expected_scg1 = 0;
    check_outputs("Status clear");
    
    // Test 9: Stack pointer write
    @(negedge mclk);
    reg_sp_val = 16'h2000;
    reg_sp_wr = 1;
    @(negedge mclk);
    reg_sp_wr = 0;
    expected_regs[1] = 16'h2000;
    check_read_registers(1, 1, "SP write");
    
    // Test 10: PC call operation
    @(negedge mclk);
    pc = 16'h3000;
    reg_dest_val = 16'h4000;
    reg_pc_call = 1;
    reg_dest_wr = 1;
    inst_dest = 16'h0001;  // R0
    @(negedge mclk);
    reg_pc_call = 0;
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    if (pc_sw !== 16'h4000) $fatal(1, "FAIL: PC call - pc_sw mismatch");
    if (pc_sw_wr !== 1) $fatal(1, "FAIL: PC call - pc_sw_wr mismatch");
    @(negedge mclk);
    if (pc_sw_wr !== 0) $fatal(1, "FAIL: PC call - pc_sw_wr should be 0 after cycle");
    
    // Test 11: PC write (not call)
    @(negedge mclk);
    pc = 16'h5000;
    reg_dest_val = 16'h6000;
    reg_dest_wr = 1;
    inst_dest = 16'h0001;  // R0
    @(negedge mclk);
    reg_dest_wr = 0;
    inst_dest = 16'h0000;
    if (pc_sw !== 16'h6000) $fatal(1, "FAIL: PC write - pc_sw mismatch");
    if (pc_sw_wr !== 1) $fatal(1, "FAIL: PC write - pc_sw_wr mismatch");
    @(negedge mclk);
    if (pc_sw_wr !== 0) $fatal(1, "FAIL: PC write - pc_sw_wr should be 0 after cycle");
    
    // Test 12: Multiple register writes in same cycle
    @(negedge mclk);
    inst_dest = 16'h0008;  // R3
    reg_dest_val = 16'h1111;
    reg_dest_wr = 1;
    inst_src = 16'h0010;  // R4
    reg_incr = 1;
    @(negedge mclk);
    reg_dest_wr = 0;
    reg_incr = 0;
    inst_dest = 16'h0000;
    inst_src = 16'h0000;
    expected_regs[3] = 16'h1111;
    expected_regs[4] = 16'hABCD + 2;  // Previous value + 2
    check_read_registers(3, 4, "Multiple operations");
    
    // Test 13: Byte write to status register using reg_sr_wr
    write_status_register(16'h00FF, 1);
    check_outputs("Byte status write");
    
    // Test 14: Verify all registers after various operations
    check_read_registers(0, 1, "Final check R0-R1");
    check_read_registers(2, 3, "Final check R2-R3");
    check_read_registers(4, 5, "Final check R4-R5");
    check_read_registers(6, 7, "Final check R6-R7");
    
    // Test 15: Reset clears everything
    reset_dut();
    @(negedge mclk);
    check_outputs("Post-reset");
    check_read_registers(0, 1, "Post-reset R0-R1");
    check_read_registers(2, 3, "Post-reset R2-R3");
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Watchdog timeout
initial begin
    #10000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
