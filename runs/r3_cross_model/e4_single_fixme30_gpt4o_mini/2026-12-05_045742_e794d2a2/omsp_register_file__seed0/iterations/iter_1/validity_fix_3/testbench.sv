module tb_omsp_register_file;

    // Parameters
    localparam NUM_REGS = 16;
    localparam BYTE_WIDTH = 1;
    localparam WORD_WIDTH = 0;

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
        pc = 16'h0000; // Initialize PC to 0
        puc = 1;
        #10;
        puc = 0; // Release reset

        // Wait for one clock cycle after releasing reset
        #10;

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

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Check Reset Behavior
    task check_reset();
        // Assert reset
        puc = 1; #10;
        puc = 0; // Release reset

        // Wait for one clock cycle after releasing reset
        #10;

        // Check all registers are reset
        for (int i = 0; i < NUM_REGS; i++) begin
            if (reg_dest[i] !== 16'h0000) 
                $fatal(1, "[REQ_RESET] FAIL: Register r%d not reset to 0", i);
        end
        
        // Check status register
        if (status !== 4'b0000) 
            $fatal(1, "[REQ_RESET] FAIL: Status register not cleared to 0");

        // Check r0 reflects the current pc value
        if (reg_src !== pc) 
            $fatal(1, "[REQ_RESET] FAIL: Register r0 not reflecting PC value");
    endtask

    // Test Destination Register Write
    task test_dest_register_write();
        // Test word write to r3
        inst_bw = WORD_WIDTH;
        inst_dest = 16'h0008; // r3
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        #10;
        if (reg_dest !== 16'hABCD) 
            $fatal(1, "[REQ_DEST_REGISTER_WRITE] FAIL: r3 not written correctly");

        // Test byte write to r4
        inst_bw = BYTE_WIDTH;
        inst_dest = 16'h0010; // r4
        reg_dest_val = 16'h1234; // Only lower byte should be written
        reg_dest_wr = 1;
        #10;
        if (reg_dest !== 16'h0034) 
            $fatal(1, "[REQ_DEST_REGISTER_WRITE] FAIL: r4 not written correctly for byte");

        // Additional tests for other registers...
    endtask

    // Test Stack Pointer Write
    task test_stack_pointer_write();
        // Write to stack pointer r1
        reg_sp_val = 16'h1234;
        reg_sp_wr = 1;
        #10;
        if (reg_dest !== 16'h1234) 
            $fatal(1, "[REQ_STACK_POINTER_WRITE] FAIL: Stack pointer r1 not written correctly");

        // Test odd value
        reg_sp_val = 16'h1235; // Should mask bit 0
        reg_sp_wr = 1;
        #10;
        if (reg_dest !== 16'h1234) 
            $fatal(1, "[REQ_STACK_POINTER_WRITE] FAIL: Stack pointer r1 not masked correctly");
    endtask

    // Test Register Increment
    task test_register_increment();
        // Increment r3
        inst_src = 16'h0008; // r3
        reg_incr = 1;
        #10;
        if (reg_dest !== 16'hABCE) 
            $fatal(1, "[REQ_REGISTER_INCREMENT] FAIL: r3 not incremented correctly");

        // Additional increment tests...
    endtask

    // Test Status Register Update
    task test_status_register_update();
        // Clear status register
        reg_sr_clr = 1;
        #10;
        if (status !== 4'b0000) 
            $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: Status register not cleared");

        // Update status flags
        alu_stat = 4'b1010; // Example flags
        alu_stat_wr = 4'b1111; // Write all flags
        #10;
        if (status !== 4'b1010) 
            $fatal(1, "[REQ_STATUS_REGISTER_UPDATE] FAIL: Status register not updated correctly");
    endtask

    // Test Status Outputs
    task test_status_outputs();
        // Check outputs based on status register
        if (gie !== status[3]) 
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: GIE output mismatch");
        if (cpuoff !== status[4]) 
            $fatal(1, "[REQ_STATUS_OUTPUTS] FAIL: CPUOFF output mismatch");
        // Additional checks...
    endtask

    // Test Source Read
    task test_source_read();
        // Initialize pc for r0 check
        pc = 16'h5678; // Set PC to a known value
        inst_src = 16'h0000; // r0
        #10;
        if (reg_src !== pc) 
            $fatal(1, "[REQ_SOURCE_READ] FAIL: r0 read mismatch");

        // Additional source read tests...
    endtask

    // Test Destination Read
    task test_destination_read();
        // Check reading from r3
        inst_dest = 16'h0008; // r3
        #10;
        if (reg_dest !== 16'hABCD) 
            $fatal(1, "[REQ_DESTINATION_READ] FAIL: r3 read mismatch");

        // Additional destination read tests...
    endtask

    // Test PC Switch
    task test_pc_switch();
        // Write to PC
        inst_dest = 16'h0000; // r0
        reg_dest_val = 16'h5678;
        reg_dest_wr = 1;
        reg_pc_call = 1;
        #10;
        if (pc_sw !== 16'h5678) 
            $fatal(1, "[REQ_PC_SWITCH] FAIL: PC switch not updated correctly");
    endtask

endmodule
