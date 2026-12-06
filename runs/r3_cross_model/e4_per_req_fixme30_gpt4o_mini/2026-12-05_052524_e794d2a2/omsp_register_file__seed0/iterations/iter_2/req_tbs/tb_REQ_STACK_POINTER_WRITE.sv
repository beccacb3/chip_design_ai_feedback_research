module tb_REQ_STACK_POINTER_WRITE;

    // DUT signals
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

    // Instantiate the DUT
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
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;

        // Test scenarios
        test_sp_write_active();
        test_sp_write_odd_value();
        test_sp_write_with_increment();
        test_destination_write_priority();

        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end

    // Task to test stack pointer write active
    task test_sp_write_active();
        reg_sp_val = 16'h0002; // Set stack pointer value
        reg_sp_wr = 1; // Enable stack pointer write
        #10; // Wait for clock edge
        // Check after a clock edge
        #10; 
        if (dut.reg_src !== 16'h0002) 
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Stack pointer write active failed.");
        reg_sp_wr = 0; // Disable stack pointer write
    endtask

    // Task to test stack pointer write with an odd value
    task test_sp_write_odd_value();
        reg_sp_val = 16'h0003; // Set odd stack pointer value
        reg_sp_wr = 1; // Enable stack pointer write
        #10; // Wait for clock edge
        // Check after a clock edge
        #10; 
        if (dut.reg_src !== 16'h0000) // Bit 0 should be masked to zero
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Stack pointer write with odd value failed.");
        reg_sp_wr = 0; // Disable stack pointer write
    endtask

    // Task to test stack pointer write with increment
    task test_sp_write_with_increment();
        reg_sp_val = 16'h0004; // Set stack pointer value
        reg_sp_wr = 1; // Enable stack pointer write
        reg_incr = 1; // Enable increment
        #10; // Wait for clock edge
        // Check after a clock edge
        #10; 
        if (dut.reg_src !== 16'h0004) // Stack pointer write should take priority
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Stack pointer write with increment failed.");
        reg_sp_wr = 0; // Disable stack pointer write
        reg_incr = 0; // Disable increment
    endtask

    // Task to test destination write priority over stack pointer write
    task test_destination_write_priority();
        reg_dest_val = 16'h00FF; // Set destination value
        inst_dest = 16'h0001; // Select destination register
        reg_dest_wr = 1; // Enable destination write
        reg_sp_val = 16'h0002; // Set stack pointer value
        reg_sp_wr = 1; // Enable stack pointer write
        #10; // Wait for clock edge
        // Check after a clock edge
        #10; 
        if (dut.reg_dest !== 16'h00FF) // Destination write should take priority
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Destination write priority failed.");
        reg_dest_wr = 0; // Disable destination write
        reg_sp_wr = 0; // Disable stack pointer write
    endtask

endmodule
