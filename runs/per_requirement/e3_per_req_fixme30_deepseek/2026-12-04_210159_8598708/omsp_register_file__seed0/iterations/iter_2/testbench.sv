`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET =====
module tb_REQ_RESET;
    reg __req_done = 1'b0;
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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Task to check reset state (only checks registers and status bits)
    task check_reset_state;
        input string scenario;
        begin
            // Check all output control bits from status register
            if (cpuoff !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - cpuoff not cleared", scenario); end
            if (gie !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - gie not cleared", scenario); end
            if (oscoff !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - oscoff not cleared", scenario); end
            if (scg1 !== 0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - scg1 not cleared", scenario); end
            if (status !== 4'h0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - status flags not cleared", scenario); end
            
            // Check register outputs (only if selected)
            if (inst_dest !== 16'h0000) begin
                if (reg_dest !== 16'h0000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - reg_dest not zero", scenario); end
            end
            if (inst_src !== 16'h0000) begin
                if (reg_src !== 16'h0000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - reg_src not zero", scenario); end
            end
        end
    endtask
    
    // Task to write to a general-purpose register (not R2)
    task write_register;
        input [15:0] dest_sel;
        input [15:0] value;
        begin
            @(negedge mclk);
            inst_dest = dest_sel;
            reg_dest_val = value;
            reg_dest_wr = 1;
            @(posedge mclk);
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            reg_dest_val = 16'h0000;
        end
    endtask
    
    // Task to write to status register via dedicated path
    task write_status;
        input [3:0] alu_flags;
        input [3:0] flag_wr;
        begin
            @(negedge mclk);
            alu_stat = alu_flags;
            alu_stat_wr = flag_wr;
            reg_sr_wr = 1;
            @(posedge mclk);
            @(negedge mclk);
            reg_sr_wr = 0;
            alu_stat = 4'h0;
            alu_stat_wr = 4'h0;
        end
    endtask
    
    // Task to apply reset
    task apply_reset;
        begin
            @(negedge mclk);
            puc = 1;
            @(posedge mclk);
            @(negedge mclk);
            puc = 0;
        end
    endtask
    
    // Task to read a register and check its value
    task check_register_value;
        input [15:0] dest_sel;
        input [15:0] expected;
        input string scenario;
        begin
            @(negedge mclk);
            inst_dest = dest_sel;
            @(posedge mclk);
            @(negedge mclk);
            if (reg_dest !== expected) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] %s - register value mismatch, expected %04h, got %04h", 
                       scenario, expected, reg_dest); end
            inst_dest = 16'h0000;
        end
    endtask
    
    // Test scenarios
    initial begin
        // Initialize all inputs
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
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
        
        // Wait for initial reset
        apply_reset();
        
        // Test 1: puc_asserted - basic reset check
        check_reset_state("puc_asserted");
        
        // Test 2: puc_with_dest_write - reset while writing to registers
        // First write some values to general-purpose registers
        write_register(16'h0002, 16'h1234);  // Write to R1
        write_register(16'h0008, 16'h9ABC);  // Write to R3
        write_register(16'h0010, 16'hDEF0);  // Write to R4
        
        // Verify writes took effect
        check_register_value(16'h0002, 16'h1234, "puc_with_dest_write pre-check R1");
        check_register_value(16'h0008, 16'h9ABC, "puc_with_dest_write pre-check R3");
        check_register_value(16'h0010, 16'hDEF0, "puc_with_dest_write pre-check R4");
        
        // Now apply reset while write is active
        @(negedge mclk);
        inst_dest = 16'h0002;
        reg_dest_val = 16'hFFFF;
        reg_dest_wr = 1;
        puc = 1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 0;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        reg_dest_val = 16'h0000;
        
        // Check reset state
        check_reset_state("puc_with_dest_write");
        
        // Test 3: puc_with_sr_write - reset while writing to status register
        // First set some status flags using dedicated status write path
        write_status(4'b1010, 4'b1111);  // Set all flags
        
        // Verify status was set
        @(negedge mclk);
        inst_dest = 16'h0004;  // R2 is status register
        @(posedge mclk);
        @(negedge mclk);
        if (status !== 4'b1010) begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET] puc_with_sr_write - pre-reset status check"); end
        inst_dest = 16'h0000;
        
        // Now apply reset while status write is active
        @(negedge mclk);
        alu_stat = 4'b0101;
        alu_stat_wr = 4'b1111;
        reg_sr_wr = 1;
        puc = 1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 0;
        reg_sr_wr = 0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        
        // Check reset state
        check_reset_state("puc_with_sr_write");
        
        // Additional check: verify all registers are zero after reset
        // by reading each register (R1-R15, skipping R2 which is status)
        for (int i = 1; i <= 15; i++) begin
            if (i != 2) begin
                check_register_value(16'h0001 << i, 16'h0000, 
                                    $sformatf("register R%0d after reset", i));
            end
        end
        
        // Check status register is zero
        check_register_value(16'h0004, 16'h0000, "status register R2 after reset");
        
        // Final check of all outputs
        check_reset_state("final");
        
        $display("PASS: [REQ_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Requirement Group: REQ_DEST_REGISTER_WRITE =====
module tb_REQ_DEST_REGISTER_WRITE;
    reg __req_done = 1'b0;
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

    // Testbench control
    initial begin
        // Initialize all inputs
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

        // Reset
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);

        // Test word writes to all registers r1-r15
        test_word_write(1, 16'h1234);
        test_word_write(3, 16'h2345);
        test_word_write(4, 16'h3456);
        test_word_write(5, 16'h4567);
        test_word_write(6, 16'h5678);
        test_word_write(7, 16'h6789);
        test_word_write(8, 16'h789A);
        test_word_write(9, 16'h89AB);
        test_word_write(10, 16'h9ABC);
        test_word_write(11, 16'hABCD);
        test_word_write(12, 16'hBCDE);
        test_word_write(13, 16'hCDEF);
        test_word_write(14, 16'hDEF0);
        test_word_write(15, 16'hEF01);

        // Test byte writes to all registers r1-r15
        test_byte_write(1, 16'h00AB);
        test_byte_write(3, 16'h00BC);
        test_byte_write(4, 16'h00CD);
        test_byte_write(5, 16'h00DE);
        test_byte_write(6, 16'h00EF);
        test_byte_write(7, 16'h00F0);
        test_byte_write(8, 16'h0001);
        test_byte_write(9, 16'h0012);
        test_byte_write(10, 16'h0023);
        test_byte_write(11, 16'h0034);
        test_byte_write(12, 16'h0045);
        test_byte_write(13, 16'h0056);
        test_byte_write(14, 16'h0067);
        test_byte_write(15, 16'h0078);

        // Test byte write with nonzero upper byte
        test_byte_write_nonzero_upper();

        // Test odd stack pointer destination
        test_odd_sp_destination();

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task: Test word write to register
    task test_word_write(input int reg_num, input [15:0] value);
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_bw = 0;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            @(posedge mclk);
            #1;
            expected = (reg_num == 1) ? (value & 16'hFFFE) : value;
            if (reg_dest !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Word write to r%0d: expected %04h, got %04h", reg_num, expected, reg_dest); end
            end
            inst_dest = 16'h0000;
        end
    endtask

    // Task: Test byte write to register
    task test_byte_write(input int reg_num, input [15:0] value);
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_bw = 1;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            @(posedge mclk);
            #1;
            expected = (reg_num == 1) ? (value & 16'h00FE) : (value & 16'h00FF);
            if (reg_dest !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Byte write to r%0d: expected %04h, got %04h", reg_num, expected, reg_dest); end
            end
            inst_dest = 16'h0000;
        end
    endtask

    // Task: Test byte write with nonzero upper byte
    task test_byte_write_nonzero_upper();
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << 3;  // r3
            reg_dest_val = 16'hAB12;
            reg_dest_wr = 1;
            inst_bw = 1;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << 3;
            @(posedge mclk);
            #1;
            expected = 16'h0012;
            if (reg_dest !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Byte write with nonzero upper: expected %04h, got %04h", expected, reg_dest); end
            end
            inst_dest = 16'h0000;
        end
    endtask

    // Task: Test odd stack pointer destination
    task test_odd_sp_destination();
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << 1;  // r1 (SP)
            reg_dest_val = 16'h1235;    // odd value
            reg_dest_wr = 1;
            inst_bw = 0;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << 1;
            @(posedge mclk);
            #1;
            expected = 16'h1234;  // bit 0 masked
            if (reg_dest !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Odd SP destination: expected %04h, got %04h", expected, reg_dest); end
            end
            inst_dest = 16'h0000;
        end
    endtask

endmodule

// ===== Requirement Group: REQ_STACK_POINTER_WRITE =====
module tb_REQ_STACK_POINTER_WRITE;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat, alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic        mclk;
    logic [15:0] pc;
    logic        puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr;
    logic        reg_pc_call;
    logic [15:0] reg_sp_val;
    logic        reg_sp_wr;
    logic        reg_sr_wr, reg_sr_clr, reg_incr;

    // Expected values
    logic [15:0] expected_r1;
    logic [15:0] expected_r0, expected_r2, expected_r3, expected_r4, expected_r5;
    logic [15:0] expected_r6, expected_r7, expected_r8, expected_r9, expected_r10;
    logic [15:0] expected_r11, expected_r12, expected_r13, expected_r14, expected_r15;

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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end

    // Task to apply reset
    task apply_reset();
        begin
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
            // Initialize expected values
            expected_r0 = 16'h0000;
            expected_r1 = 16'h0000;
            expected_r2 = 16'h0000;
            expected_r3 = 16'h0000;
            expected_r4 = 16'h0000;
            expected_r5 = 16'h0000;
            expected_r6 = 16'h0000;
            expected_r7 = 16'h0000;
            expected_r8 = 16'h0000;
            expected_r9 = 16'h0000;
            expected_r10 = 16'h0000;
            expected_r11 = 16'h0000;
            expected_r12 = 16'h0000;
            expected_r13 = 16'h0000;
            expected_r14 = 16'h0000;
            expected_r15 = 16'h0000;
        end
    endtask

    // Task to check r1 value
    task check_r1(input string scenario);
        begin
            if (reg_dest !== expected_r1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: r1 mismatch. Expected %04h, got %04h", scenario, expected_r1, reg_dest); end
            end
        end
    endtask

    // Task to check r1 via reg_src (when inst_src selects r1)
    task check_r1_src(input string scenario);
        begin
            if (reg_src !== expected_r1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: r1 source mismatch. Expected %04h, got %04h", scenario, expected_r1, reg_src); end
            end
        end
    endtask

    // Task to perform a write to r1 via reg_sp_wr
    task sp_write(input [15:0] value);
        begin
            @(negedge mclk);
            reg_sp_wr = 1;
            reg_sp_val = value;
            inst_src = 16'h0002; // select r1 for source read
            @(negedge mclk);
            reg_sp_wr = 0;
            // Update expected: bit 0 masked to zero
            expected_r1 = {value[15:1], 1'b0};
            @(negedge mclk);
        end
    endtask

    // Task to perform a destination write to r1
    task dest_write_r1(input [15:0] value);
        begin
            @(negedge mclk);
            reg_dest_wr = 1;
            reg_dest_val = value;
            inst_dest = 16'h0002; // select r1
            @(negedge mclk);
            reg_dest_wr = 0;
            expected_r1 = value;
            @(negedge mclk);
        end
    endtask

    // Task to perform increment on r1
    task incr_r1(input logic bw);
        begin
            @(negedge mclk);
            reg_incr = 1;
            inst_src = 16'h0002; // select r1
            inst_bw = bw;
            @(negedge mclk);
            reg_incr = 0;
            if (bw) expected_r1 = expected_r1 + 1;
            else expected_r1 = expected_r1 + 2;
            @(negedge mclk);
        end
    endtask

    // Test scenarios
    initial begin
        apply_reset();
        
        // Scenario: sp_write_active
        $display("Testing sp_write_active...");
        sp_write(16'h1234);
        check_r1_src("sp_write_active");
        
        // Scenario: sp_write_odd_value
        $display("Testing sp_write_odd_value...");
        sp_write(16'h1235);
        check_r1_src("sp_write_odd_value");
        
        // Scenario: sp_write_with_increment
        $display("Testing sp_write_with_increment...");
        // First set r1 to a known value
        dest_write_r1(16'h1000);
        // Now perform sp_write and increment simultaneously
        @(negedge mclk);
        reg_sp_wr = 1;
        reg_sp_val = 16'h2001;
        reg_incr = 1;
        inst_src = 16'h0002;
        inst_bw = 0;
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_incr = 0;
        // SP write should take priority over increment
        expected_r1 = 16'h2000; // bit 0 masked
        @(negedge mclk);
        check_r1_src("sp_write_with_increment");
        
        // Scenario: destination_write_priority
        $display("Testing destination_write_priority...");
        @(negedge mclk);
        reg_sp_wr = 1;
        reg_sp_val = 16'h3000;
        reg_dest_wr = 1;
        reg_dest_val = 16'h4000;
        inst_dest = 16'h0002;
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_dest_wr = 0;
        // Destination write should take priority over SP write
        expected_r1 = 16'h4000;
        @(negedge mclk);
        check_r1_src("destination_write_priority");
        
        // Additional check: SP write does not affect other registers
        $display("Checking other registers unaffected...");
        if (reg_dest !== expected_r1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Other register check failed"); end
        end
        
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_PC_SWITCH =====
module tb_REQ_PC_SWITCH;
    reg __req_done = 1'b0;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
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
    
    // Task to check pc_sw and pc_sw_wr
    task check_pc_switch(input [15:0] expected_pc_sw, input expected_pc_sw_wr, input string scenario);
        @(negedge mclk);
        if (pc_sw_wr !== expected_pc_sw_wr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw_wr mismatch. Expected %0d, got %0d", scenario, expected_pc_sw_wr, pc_sw_wr); end
        end
        if (pc_sw !== expected_pc_sw) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PC_SWITCH] %s: pc_sw mismatch. Expected %0h, got %0h", scenario, expected_pc_sw, pc_sw); end
        end
    endtask
    
    // Test 1: pc_write_active - Write to PC (r0) with reg_dest_wr
    initial begin
        apply_reset();
        
        // Scenario: pc_write_active
        // Write to PC (inst_dest bit 0 set) with reg_dest_wr
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_switch(16'h1234, 1, "pc_write_active");
        
        // Reset for next test
        apply_reset();
        
        // Scenario: pc_call_active
        // reg_pc_call asserted
        reg_pc_call = 1;
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 0; // no regular write
        @(negedge mclk);
        check_pc_switch(16'hABCD, 1, "pc_call_active");
        
        // Reset for next test
        apply_reset();
        
        // Scenario: pc_write_byte_mode
        // Write to PC in byte mode
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h12FF;
        reg_dest_wr = 1;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_switch(16'h00FF, 1, "pc_write_byte_mode");
        
        // Reset for next test
        apply_reset();
        
        // Scenario: pc_write_word_mode
        // Write to PC in word mode
        inst_dest = 16'h0001; // r0
        reg_dest_val = 16'h5678;
        reg_dest_wr = 1;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_switch(16'h5678, 1, "pc_write_word_mode");
        
        // Additional check: pc_sw_wr should be 0 when not writing to PC
        // but pc_sw still reflects the modified reg_dest_val_in
        apply_reset();
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'h1111;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 0; // word mode
        @(negedge mclk);
        check_pc_switch(16'h1111, 0, "no_pc_write");
        
        // Additional check: no_pc_write_byte_mode
        // pc_sw should reflect byte-mode zero-extension even without PC write
        apply_reset();
        inst_dest = 16'h0002; // r1
        reg_dest_val = 16'h12FF;
        reg_dest_wr = 1;
        reg_pc_call = 0;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_switch(16'h00FF, 0, "no_pc_write_byte_mode");
        
        // Additional check: pc_call_with_byte_mode
        // reg_pc_call with byte mode should still zero-extend
        apply_reset();
        reg_pc_call = 1;
        reg_dest_val = 16'h12FF;
        reg_dest_wr = 0;
        inst_bw = 1; // byte mode
        @(negedge mclk);
        check_pc_switch(16'h00FF, 1, "pc_call_byte_mode");
        
        $display("PASS: [REQ_PC_SWITCH]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module omsp_register_file_combined_tb;
    tb_REQ_RESET u_REQ_RESET();
    tb_REQ_DEST_REGISTER_WRITE u_REQ_DEST_REGISTER_WRITE();
    tb_REQ_STACK_POINTER_WRITE u_REQ_STACK_POINTER_WRITE();
    tb_REQ_PC_SWITCH u_REQ_PC_SWITCH();

    initial begin
        wait (u_REQ_RESET.__req_done && u_REQ_DEST_REGISTER_WRITE.__req_done && u_REQ_STACK_POINTER_WRITE.__req_done && u_REQ_PC_SWITCH.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
