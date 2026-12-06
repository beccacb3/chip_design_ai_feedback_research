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
        #10; // Wait for clock edge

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
        puc = 1; #10; puc = 0; // Release reset
        #10; // Wait for clock edge
        // Check status register
        if (status !== 4'b0000) $fatal(1, "[REQ_RESET] FAIL: Status register not cleared on reset");
        // Check other registers...
        if (reg_dest !== 16'b0) $fatal(1, "[REQ_RESET] FAIL: reg_dest not cleared on reset");
        if (reg_src !== 16'b0) $fatal(1, "[REQ_RESET] FAIL: reg_src not cleared on reset");
        if (reg_sp_val !== 16'b0) $fatal(1, "[REQ_RESET] FAIL: Stack pointer not cleared on reset");
        // Add checks for other registers as needed
    endtask

    // Test Destination Register Write
    task test_dest_register_write();
        reg_dest_val = 16'h1234; // Value to write
        inst_dest = 16'b0000000000000001; // Select r1
        reg_dest_wr = 1; // Enable write
        #10; // Wait for clock edge
        reg_dest_wr = 0; // Disable write
        #10; // Wait for clock edge to sample output
        if (reg_dest !== 16'h1234) $fatal(1, "[REQ_DEST_REGISTER_WRITE] FAIL: r1 not written correctly");
        // Repeat for other registers...
    endtask

    // Test Stack Pointer Write
    task test_stack_pointer_write();
        reg_sp_val = 16'h5678; // Value to write
        reg_sp_wr = 1; // Enable write
        #10; // Wait for clock edge
        reg_sp_wr = 0; // Disable write
        #10; // Wait for clock edge to sample output
        if (reg_dest !== 16'h5678) $fatal(1, "[REQ_STACK_POINTER_WRITE] FAIL: Stack pointer not written correctly");
    endtask

    // Test Register Increment
    task test_register_increment();
        inst_src = 16'b0000000000000001; // Select r1
        reg_incr = 1; // Enable increment
        #10; // Wait for clock edge
        reg_incr = 0; // Disable increment
        #10; // Wait for clock edge to sample output
        // Check if r1 has been incremented correctly
        if (reg_src !== 16'h0001) $fatal(1, "[REQ_REGISTER_INCREMENT] FAIL: r1 not incremented correctly");
    endtask

    // Test Status Register Update
    task test_status_register_update();
        reg_sr_clr = 1; // Enable clear
        #10; // Wait for clock edge
        reg_sr_clr = 0; // Disable clear
        #10; // Wait for clock edge to sample output
        if (status !== 4'b0000) $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: Status register not cleared");
    endtask

    // Test Status Outputs
    task test_status_outputs();
        alu_stat = 4'b1000; // Set carry flag
        alu_stat_wr = 4'b0001; // Enable carry flag write
        #10; // Wait for clock edge
        // Check if outputs reflect the status register
        if (cpuoff !== status[4]) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: cpuoff output incorrect");
        if (gie !== status[3]) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: gie output incorrect");
        if (oscoff !== status[5]) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: oscoff output incorrect");
        if (scg1 !== status[7]) $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: scg1 output incorrect");
    endtask

    // Test Source Read
    task test_source_read();
        inst_src = 16'b0000000000000001; // Select r1
        #10; // Wait for clock edge
        // Check if reg_src reflects the value of r1
        if (reg_src !== 16'h0000) $fatal(1, "[REQ_SOURCE_READ] FAIL: reg_src does not reflect r1 value");
    endtask

    // Test Destination Read
    task test_destination_read();
        inst_dest = 16'b0000000000000001; // Select r1
        #10; // Wait for clock edge
        // Check if reg_dest reflects the value of r1
        if (reg_dest !== 16'h1234) $fatal(1, "[REQ_DESTINATION_READ] FAIL: reg_dest does not reflect r1 value");
    endtask

    // Test PC Switch
    task test_pc_switch();
        inst_dest = 16'b0000000000000000; // Select PC
        reg_dest_val = 16'hABCD; // Value to write
        reg_dest_wr = 1; // Enable write
        #10; // Wait for clock edge
        reg_dest_wr = 0; // Disable write
        #10; // Wait for clock edge to sample output
        if (pc_sw !== 16'hABCD) $fatal(1, "[REQ_PC_SWITCH] FAIL: pc_sw not updated correctly");
    endtask

endmodule
