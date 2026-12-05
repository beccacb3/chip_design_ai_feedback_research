module tb_omsp_register_file;

    // Parameters
    localparam NUM_REGS = 16;
    
    // DUT Signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic scg1;
    logic [3:0] status;
    
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic mclk;
    logic [15:0] pc;
    logic puc;
    logic [15:0] reg_dest_val;
    logic reg_dest_wr;
    logic reg_pc_call;
    logic [15:0] reg_sp_val;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;

    // DUT Instance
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

    // Clock Generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test Procedure
    initial begin
        // Initialize signals
        pc = 16'h0000; // Initialize pc to 0
        puc = 1;
        #10;
        puc = 0; // Release reset

        // Wait for DUT to stabilize after reset
        #20; // Allow time for registers to initialize

        // Test Reset Behavior [REQ_RESET]
        check_reset();

        // Test Destination Register Write [REQ_DEST_REGISTER_WRITE]
        test_dest_register_write();

        // Test Stack Pointer Write [REQ_STACK_POINTER_WRITE]
        test_stack_pointer_write();

        // Test Register Increment [REQ_REGISTER_INCREMENT]
        test_register_increment();

        // Test Status Register Update [REQ_STATUS_REGISTER_UPDATE]
        test_status_register_update();

        // Test Status Outputs [REQ_STATUS_OUTPUTS]
        test_status_outputs();

        // Test Source Read [REQ_SOURCE_READ]
        test_source_read();

        // Test Destination Read [REQ_DESTINATION_READ]
        test_destination_read();

        // Test PC Switch [REQ_PC_SWITCH]
        test_pc_switch();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to check reset behavior
    task check_reset();
        // Assert reset
        puc = 1; #10; puc = 0;

        // Wait for DUT to stabilize after reset
        #20;

        // Check all registers are reset
        for (int i = 0; i < NUM_REGS; i++) begin
            if (i == 0) begin
                if (reg_src !== pc) 
                    $fatal(1, "[REQ_RESET] FAIL: Register r0 not reset to pc value");
            end else begin
                if (reg_dest !== 16'h0000) 
                    $fatal(1, "[REQ_RESET] FAIL: Register r%d not reset to 0", i);
            end
        end
        if (status !== 4'b0000) 
            $fatal(1, "[REQ_RESET] FAIL: Status register not cleared to 0");
    endtask

    // Task to test destination register write
    task test_dest_register_write();
        // Test word write to r3
        inst_bw = 0; // Word operation
        reg_dest_val = 16'hABCD;
        inst_dest = 16'b0000_0000_0000_1000; // r3
        reg_dest_wr = 1; #10; reg_dest_wr = 0; #10;

        if (reg_dest !== 16'hABCD) 
            $fatal(1, "[REQ_DEST_REGISTER_WRITE] FAIL: r3 not written correctly");

        // Test byte write to r4
        inst_bw = 1; // Byte operation
        reg_dest_val = 16'h00FF; // Only lower byte should be written
        inst_dest = 16'b0000_0000_0001_0000; // r4
        reg_dest_wr = 1; #10; reg_dest_wr = 0; #10;

        if (reg_dest !== 16'h00FF) 
            $fatal(1, "[REQ_DEST_REGISTER_WRITE] FAIL: r4 not written correctly for byte operation");
    endtask

    // Task to test stack pointer write
    task test_stack_pointer_write();
        // Write to stack pointer r1
        reg_sp_val = 16'h1234;
        reg_sp_wr = 1; #10; reg_sp_wr = 0; #10;

        if (reg_dest !== 16'h1234) 
            $fatal(1, "[REQ_STACK_POINTER_WRITE] FAIL: Stack pointer r1 not written correctly");

        // Test odd value
        reg_sp_val = 16'h1235; // Should mask bit 0
        reg_sp_wr = 1; #10; reg_sp_wr = 0; #10;

        if (reg_dest !== 16'h1234) 
            $fatal(1, "[REQ_STACK_POINTER_WRITE] FAIL: Stack pointer r1 not masked correctly");
    endtask

    // Task to test register increment
    task test_register_increment();
        // Increment r3
        inst_bw = 0; // Word operation
        inst_src = 16'b0000_0000_0000_1000; // r3
        reg_incr = 1; #10; reg_incr = 0; #10;

        if (reg_dest !== 16'hABCE) 
            $fatal(1, "[REQ_REGISTER_INCREMENT] FAIL: r3 not incremented correctly");

        // Increment r4
        inst_bw = 1; // Byte operation
        inst_src = 16'b0000_0000_0001_0000; // r4
        reg_incr = 1; #10; reg_incr = 0; #10;

        if (reg_dest !== 16'h00FF) 
            $fatal(1, "[REQ_REGISTER_INCREMENT] FAIL: r4 not incremented correctly for byte operation");
    endtask

    // Task to test status register update
    task test_status_register_update();
        // Clear status register
        reg_sr_clr = 1; #10; reg_sr_clr = 0; #10;

        if (status !== 4'b0000) 
            $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: Status register not cleared");

        // Update status register
        alu_stat = 4'b1010; // Set some flags
        alu_stat_wr = 4'b1111; // Write all flags
        #10;

        if (status !== 4'b1010) 
            $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: Status register not updated correctly");
    endtask

    // Task to test status outputs
    task test_status_outputs();
        // Check status flags
        if (status[0] !== gie) 
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: GIE output mismatch");
        if (status[1] !== cpuoff) 
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: CPUOFF output mismatch");
        if (status[2] !== oscoff) 
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: OSCOFF output mismatch");
        if (status[3] !== scg1) 
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: SCG1 output mismatch");
    endtask

    // Task to test source read
    task test_source_read();
        // Read from r0
        inst_src = 16'b0000_0000_0000_0001; // r0
        #10;

        if (reg_src !== pc) 
            $fatal(1, "[REQ_SOURCE_READ] FAIL: r0 read mismatch");

        // Read from r2
        inst_src = 16'b0000_0000_0000_0010; // r2
        #10;

        if (reg_src !== status) 
            $fatal(1, "[REQ_SOURCE_READ] FAIL: r2 read mismatch");
    endtask

    // Task to test destination read
    task test_destination_read();
        // Read from r3
        inst_dest = 16'b0000_0000_0000_1000; // r3
        #10;

        if (reg_dest !== 16'hABCD) 
            $fatal(1, "[REQ_DESTINATION_READ] FAIL: r3 read mismatch");
    endtask

    // Task to test PC switch
    task test_pc_switch();
        // Write to PC
        inst_dest = 16'b0000_0000_0000_0001; // r0 (PC)
        reg_dest_val = 16'h5678;
        reg_dest_wr = 1; #10; reg_dest_wr = 0; #10;

        if (pc_sw !== 16'h5678) 
            $fatal(1, "[REQ_PC_SWITCH] FAIL: PC switch not updated correctly");
    endtask

endmodule
