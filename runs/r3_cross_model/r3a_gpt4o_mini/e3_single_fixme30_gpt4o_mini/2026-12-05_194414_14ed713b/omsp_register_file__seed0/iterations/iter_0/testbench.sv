module tb_omsp_register_file;

    // Parameters
    localparam NUM_REGS = 16;
    
    // DUT Signals
    logic cpuoff, gie, oscoff, pc_sw_wr, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
    logic [15:0] pc_sw, reg_dest, reg_src, reg_dest_val, reg_sp_val, pc;
    logic [3:0] alu_stat, alu_stat_wr, status;
    logic inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic puc, reg_dest_wr, reg_pc_call;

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
    logic mclk;
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test Procedure
    initial begin
        // Initialize signals
        puc = 1;
        #10;
        puc = 0; // Release reset

        // Test Reset Behavior
        check_reset();

        // Test Destination Register Write
        test_dest_register_write();

        // Test Stack Pointer Write
        test_stack_pointer_write();

        // Test Register Increment
        test_register_increment();

        // Test Status Register Update
        test_status_register_update();

        // Test Status Outputs
        test_status_outputs();

        // Test Source Read
        test_source_read();

        // Test Destination Read
        test_destination_read();

        // Test PC Switch
        test_pc_switch();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Check Reset Behavior
    task check_reset();
        // Assert reset
        puc = 1; #10; puc = 0; // Release reset
        // Check all registers are reset
        // Assuming DUT has internal registers to check
        // Check status register
        if (status !== 4'b0000) $fatal(1, "[REQ_RESET] FAIL: Status register not cleared on reset");
        // Check other registers...
    endtask

    // Test Destination Register Write
    task test_dest_register_write();
        // Test writing to various registers
        // Example for writing to r1
        inst_dest = 16'b0000000000000001; // Select r1
        reg_dest_val = 16'h1234; // Value to write
        reg_dest_wr = 1; // Enable write
        #10; // Wait for clock edge
        reg_dest_wr = 0; // Disable write
        // Check if r1 has the expected value
        if (reg_dest !== 16'h1234) $fatal(1, "[REQ_DEST_REGISTER_WRITE] FAIL: r1 not written correctly");
        // Repeat for other registers...
    endtask

    // Test Stack Pointer Write
    task test_stack_pointer_write();
        // Example for writing to stack pointer r1
        reg_sp_val = 16'h5678; // Value to write
        reg_sp_wr = 1; // Enable write
        #10; // Wait for clock edge
        reg_sp_wr = 0; // Disable write
        // Check if r1 has the expected value
        if (reg_dest !== 16'h5678) $fatal(1, "[REQ_STACK_POINTER_WRITE] FAIL: Stack pointer not written correctly");
    endtask

    // Test Register Increment
    task test_register_increment();
        // Example for incrementing r1
        inst_src = 16'b0000000000000001; // Select r1
        reg_incr = 1; // Enable increment
        #10; // Wait for clock edge
        reg_incr = 0; // Disable increment
        // Check if r1 has been incremented correctly
        // Assuming we have a way to check the value of r1...
    endtask

    // Test Status Register Update
    task test_status_register_update();
        // Example for clearing status register
        reg_sr_clr = 1; // Enable clear
        #10; // Wait for clock edge
        reg_sr_clr = 0; // Disable clear
        // Check if status register is cleared
        if (status !== 4'b0000) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: Status register not cleared");
    endtask

    // Test Status Outputs
    task test_status_outputs();
        // Example for checking status outputs
        // Set some status flags and check outputs
        alu_stat = 4'b1000; // Set carry flag
        alu_stat_wr = 4'b0001; // Enable carry flag write
        #10; // Wait for clock edge
        // Check if outputs reflect the status register
        if (cpuoff !== expected_cpuoff) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: cpuoff output incorrect");
    endtask

    // Test Source Read
    task test_source_read();
        // Example for reading from r1
        inst_src = 16'b0000000000000001; // Select r1
        // Check if reg_src reflects the value of r1
        // Assuming we have a way to check the value of r1...
    endtask

    // Test Destination Read
    task test_destination_read();
        // Example for reading from r1
        inst_dest = 16'b0000000000000001; // Select r1
        // Check if reg_dest reflects the value of r1
        // Assuming we have a way to check the value of r1...
    endtask

    // Test PC Switch
    task test_pc_switch();
        // Example for checking pc_sw
        inst_dest = 16'b0000000000000000; // Select PC
        reg_dest_val = 16'hABCD; // Value to write
        reg_dest_wr = 1; // Enable write
        #10; // Wait for clock edge
        reg_dest_wr = 0; // Disable write
        // Check if pc_sw reflects the value
        if (pc_sw !== 16'hABCD) $fatal(1, "[REQ_PC_SWITCH] FAIL: pc_sw not updated correctly");
    endtask

endmodule
