module tb_REQ_STATUS_OUTPUTS;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    
    // Inputs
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
    
    // Task to apply reset
    task apply_reset();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask
    
    // Task to write status register via reg_sr_wr
    // Uses inst_dest to select r2 (bit 2) and reg_dest_val for the value
    task write_sr(input [15:0] value);
        @(negedge mclk);
        inst_dest = 16'h0004;  // Select r2
        reg_sr_wr = 1;
        reg_dest_val = value;
        @(negedge mclk);
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        reg_dest_val = 16'h0000;
        #1;  // Allow combinational outputs to settle
    endtask
    
    // Task to check status outputs
    task check_status(input [3:0] expected_status, input string test_name);
        if (status !== expected_status) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s - status mismatch. Expected %b, got %b", 
                   test_name, expected_status, status);
        end
    endtask
    
    // Task to check gie output
    task check_gie(input logic expected, input string test_name);
        if (gie !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s - gie mismatch. Expected %b, got %b", 
                   test_name, expected, gie);
        end
    endtask
    
    // Task to check cpuoff output
    task check_cpuoff(input logic expected, input string test_name);
        if (cpuoff !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s - cpuoff mismatch. Expected %b, got %b", 
                   test_name, expected, cpuoff);
        end
    endtask
    
    // Task to check oscoff output
    task check_oscoff(input logic expected, input string test_name);
        if (oscoff !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s - oscoff mismatch. Expected %b, got %b", 
                   test_name, expected, oscoff);
        end
    endtask
    
    // Task to check scg1 output
    task check_scg1(input logic expected, input string test_name);
        if (scg1 !== expected) begin
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] %s - scg1 mismatch. Expected %b, got %b", 
                   test_name, expected, scg1);
        end
    endtask
    
    // Task to check all control outputs together
    task check_all_control(input logic exp_gie, input logic exp_cpuoff, 
                           input logic exp_oscoff, input logic exp_scg1, 
                           input string test_name);
        check_gie(exp_gie, test_name);
        check_cpuoff(exp_cpuoff, test_name);
        check_oscoff(exp_oscoff, test_name);
        check_scg1(exp_scg1, test_name);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        apply_reset();
        
        // Test 1: status_flags_output - Check status flags after writing to r2
        // Write value with all flags set: V=1, N=1, Z=1, C=1 (bits 8,2,1,0)
        write_sr(16'h0107);  // V=1, N=1, Z=1, C=1
        check_status(4'b1111, "status_flags_output all set");
        check_all_control(0, 0, 0, 0, "status_flags_output control bits");
        
        // Test 2: gie_output_set - Set GIE bit (bit 3)
        write_sr(16'h0008);  // GIE=1
        check_gie(1, "gie_output_set");
        check_status(4'b0000, "gie_output_set status flags");
        check_all_control(1, 0, 0, 0, "gie_output_set control bits");
        
        // Test 3: cpuoff_output_set - Set CPUOFF bit (bit 4)
        write_sr(16'h0010);  // CPUOFF=1
        check_cpuoff(1, "cpuoff_output_set");
        check_gie(0, "cpuoff_output_set gie clear");
        check_status(4'b0000, "cpuoff_output_set status flags");
        
        // Test 4: oscoff_output_set - Set OSCOFF bit (bit 5)
        write_sr(16'h0020);  // OSCOFF=1
        check_oscoff(1, "oscoff_output_set");
        check_cpuoff(0, "oscoff_output_set cpuoff clear");
        check_status(4'b0000, "oscoff_output_set status flags");
        
        // Test 5: scg1_output_set - Set SCG1 bit (bit 7)
        write_sr(16'h0080);  // SCG1=1
        check_scg1(1, "scg1_output_set");
        check_oscoff(0, "scg1_output_set oscoff clear");
        check_status(4'b0000, "scg1_output_set status flags");
        
        // Test 6: gie_output_clear - Clear GIE bit
        write_sr(16'h0000);  // Clear all
        check_gie(0, "gie_output_clear");
        check_cpuoff(0, "gie_output_clear cpuoff");
        check_oscoff(0, "gie_output_clear oscoff");
        check_scg1(0, "gie_output_clear scg1");
        check_status(4'b0000, "gie_output_clear status");
        
        // Test 7: cpuoff_output_clear - Set then clear CPUOFF
        write_sr(16'h0010);  // Set CPUOFF
        check_cpuoff(1, "cpuoff_output_clear set");
        write_sr(16'h0000);  // Clear CPUOFF
        check_cpuoff(0, "cpuoff_output_clear");
        check_status(4'b0000, "cpuoff_output_clear status");
        
        // Test 8: oscoff_output_clear - Set then clear OSCOFF
        write_sr(16'h0020);  // Set OSCOFF
        check_oscoff(1, "oscoff_output_clear set");
        write_sr(16'h0000);  // Clear OSCOFF
        check_oscoff(0, "oscoff_output_clear");
        check_status(4'b0000, "oscoff_output_clear status");
        
        // Test 9: scg1_output_clear - Set then clear SCG1
        write_sr(16'h0080);  // Set SCG1
        check_scg1(1, "scg1_output_clear set");
        write_sr(16'h0000);  // Clear SCG1
        check_scg1(0, "scg1_output_clear");
        check_status(4'b0000, "scg1_output_clear status");
        
        // Test 10: cpuoff_immediate_write - Test combinational cpuoff when r2_wr is active
        // Write via reg_sr_wr to test immediate cpuoff output
        @(negedge mclk);
        inst_dest = 16'h0004;  // Select r2
        reg_sr_wr = 1;
        reg_dest_val = 16'h0010;  // CPUOFF=1
        #1;  // Small delay to allow combinational path
        check_cpuoff(1, "cpuoff_immediate_write set");
        @(negedge mclk);
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        reg_dest_val = 16'h0000;
        check_cpuoff(1, "cpuoff_immediate_write after write");
        
        // Clear CPUOFF
        write_sr(16'h0000);
        check_cpuoff(0, "cpuoff_immediate_write clear");
        
        // Test status flags with ALU status update
        // Test selective status flag update
        @(negedge mclk);
        alu_stat = 4'b1010;  // V=1, N=0, Z=1, C=0
        alu_stat_wr = 4'b1010;  // Update V and Z only
        reg_sr_wr = 1;
        inst_dest = 16'h0004;  // Select r2
        @(negedge mclk);
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        alu_stat_wr = 4'b0000;
        #1;
        // Expected status: V=1, N=0, Z=1, C=0
        check_status(4'b1010, "status_flags_output ALU update");
        
        // Test status register clear
        @(negedge mclk);
        reg_sr_clr = 1;
        @(negedge mclk);
        reg_sr_clr = 0;
        #1;
        check_status(4'b0000, "status_flags_output clear");
        check_gie(0, "status_flags_output clear gie");
        check_cpuoff(0, "status_flags_output clear cpuoff");
        check_oscoff(0, "status_flags_output clear oscoff");
        check_scg1(0, "status_flags_output clear scg1");
        
        // Test all control bits set simultaneously
        write_sr(16'h00B8);  // SCG1=1, OSCOFF=1, CPUOFF=1, GIE=1, V=1, N=1, Z=1, C=1
        check_gie(1, "all bits set gie");
        check_cpuoff(1, "all bits set cpuoff");
        check_oscoff(1, "all bits set oscoff");
        check_scg1(1, "all bits set scg1");
        check_status(4'b1111, "all bits set status");
        
        // Test status flags with only some bits set
        write_sr(16'h0005);  // Z=1, C=1
        check_status(4'b0011, "status_flags_output ZC");
        check_gie(0, "status_flags_output ZC gie");
        check_cpuoff(0, "status_flags_output ZC cpuoff");
        check_oscoff(0, "status_flags_output ZC oscoff");
        check_scg1(0, "status_flags_output ZC scg1");
        
        // Test status flags with N and V only
        write_sr(16'h0100);  // V=1
        check_status(4'b1000, "status_flags_output V");
        write_sr(16'h0004);  // N=1
        check_status(4'b0100, "status_flags_output N");
        
        // Test cpuoff with reg_sr_wr (immediate combinational)
        @(negedge mclk);
        inst_dest = 16'h0004;  // Select r2
        reg_sr_wr = 1;
        reg_dest_val = 16'h0010;  // CPUOFF=1
        #1;
        check_cpuoff(1, "cpuoff_immediate_write sr_wr");
        @(negedge mclk);
        reg_sr_wr = 0;
        inst_dest = 16'h0000;
        reg_dest_val = 16'h0000;
        
        // Test cpuoff with reg_dest_wr (should also be immediate)
        @(negedge mclk);
        inst_dest = 16'h0004;  // r2
        reg_dest_val = 16'h0010;  // CPUOFF=1
        reg_dest_wr = 1;
        #1;
        check_cpuoff(1, "cpuoff_immediate_write dest_wr");
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        reg_dest_val = 16'h0000;
        
        // Final check: verify all outputs are in expected state
        write_sr(16'h0000);
        check_status(4'b0000, "final status clear");
        check_all_control(0, 0, 0, 0, "final control clear");
        
        $display("PASS: [REQ_STATUS_OUTPUTS]");
        $finish;
    end
    
endmodule
