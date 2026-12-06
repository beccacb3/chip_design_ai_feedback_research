module tb_REQ_STATUS_REGISTER_UPDATE;

    // DUT signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic pc_sw_wr;
    logic reg_dest_wr;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;
    logic [15:0] pc_sw;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic [15:0] reg_dest_val;
    logic [15:0] reg_sp_val;
    logic [15:0] pc;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic puc;
    logic mclk;
    logic [3:0] status;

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
        // Initialize signals
        puc = 1;
        #10;
        puc = 0; // Release reset

        // Initialize status register
        reg_dest_val = 16'h0000; // Initialize to zero
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        reg_sr_wr = 0; // Disable write

        // Test scenarios
        sr_clear_active();
        sr_write_update();
        sr_retain_flags();
        alu_flag_0_write_0();
        alu_flag_0_write_1();
        alu_flag_1_write_0();
        alu_flag_1_write_1();
        alu_flag_2_write_0();
        alu_flag_2_write_1();
        alu_flag_3_write_0();
        alu_flag_3_write_1();
        alu_priority_over_sr_write();

        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end

    // Task to check status register clear
    task sr_clear_active();
        reg_sr_clr = 1;
        #10; // Wait for clock edge
        if (status !== 4'b0000) 
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_clear_active failed");
        reg_sr_clr = 0;
    endtask

    // Task to check status register write update
    task sr_write_update();
        reg_dest_val = 16'h1234; // Example value
        reg_sr_wr = 1;
        #10; // Wait for clock edge
        if (status[3:0] !== 4'b0010) // Expect bits from reg_dest_val (bits 1:0)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_write_update failed");
        reg_sr_wr = 0;
    endtask

    // Task to check status register retain flags
    task sr_retain_flags();
        reg_dest_val = 16'h1234; // Set initial value
        reg_sr_wr = 1; // Write to status register
        #10; // Wait for clock edge
        reg_sr_wr = 0; // Disable write
        alu_stat = 4'b1010; // Example ALU status
        alu_stat_wr = 4'b0000; // No write
        #10; // Wait for clock edge
        if (status !== 4'b0010) // Check if status retained
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_retain_flags failed");
    endtask

    // Task to check ALU flag write scenarios
    task alu_flag_0_write_0();
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0001; // Write to carry
        #10; // Wait for clock edge
        if (status[0] !== 1'b0)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_0 failed");
    endtask

    task alu_flag_0_write_1();
        alu_stat = 4'b0001;
        alu_stat_wr = 4'b0001; // Write to carry
        #10; // Wait for clock edge
        if (status[0] !== 1'b1)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_0_write_1 failed");
    endtask

    task alu_flag_1_write_0();
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0010; // Write to zero
        #10; // Wait for clock edge
        if (status[1] !== 1'b0)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_0 failed");
    endtask

    task alu_flag_1_write_1();
        alu_stat = 4'b0010;
        alu_stat_wr = 4'b0010; // Write to zero
        #10; // Wait for clock edge
        if (status[1] !== 1'b1)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_1_write_1 failed");
    endtask

    task alu_flag_2_write_0();
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0100; // Write to negative
        #10; // Wait for clock edge
        if (status[2] !== 1'b0)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_0 failed");
    endtask

    task alu_flag_2_write_1();
        alu_stat = 4'b0100;
        alu_stat_wr = 4'b0100; // Write to negative
        #10; // Wait for clock edge
        if (status[2] !== 1'b1)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_2_write_1 failed");
    endtask

    task alu_flag_3_write_0();
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b1000; // Write to overflow
        #10; // Wait for clock edge
        if (status[3] !== 1'b0)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_0 failed");
    endtask

    task alu_flag_3_write_1();
        alu_stat = 4'b1000;
        alu_stat_wr = 4'b1000; // Write to overflow
        #10; // Wait for clock edge
        if (status[3] !== 1'b1)
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_3_write_1 failed");
    endtask

    // Task to check ALU priority over status register write
    task alu_priority_over_sr_write();
        reg_dest_val = 16'h5678; // Example value
        reg_sr_wr = 1;
        alu_stat = 4'b1111; // Set all flags
        alu_stat_wr = 4'b1111; // Write all flags
        #10; // Wait for clock edge
        if (status !== 4'b1111) // Expect ALU flags to take priority
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write failed");
        reg_sr_wr = 0;
    endtask

endmodule
