module tb_REQ_STATUS_REGISTER_UPDATE;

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
        // Initialize signals
        puc = 1;
        #10;
        puc = 0; // Release reset

        // Test scenarios
        test_sr_clear_active();
        test_sr_write_update();
        test_sr_retain_flags();
        test_alu_flag_write();
        test_alu_priority_over_sr_write();

        $display("PASS: [REQ_STATUS_REGISTER_UPDATE]");
        $finish;
    end

    // Task to test status register clear
    task test_sr_clear_active();
        reg_sr_clr = 1;
        #10; // Wait for clock edge
        if (status !== 4'b0000) 
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_clear_active failed");
        reg_sr_clr = 0;
    endtask

    // Task to test status register write update
    task test_sr_write_update();
        reg_dest_val = 16'hA5A5; // Example value
        reg_dest_wr = 1;
        alu_stat_wr = 4'b1111; // Write all flags
        alu_stat = 4'b1010; // Example flags
        #10; // Wait for clock edge
        if (status !== 4'b1010) 
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_write_update failed");
        reg_dest_wr = 0;
        alu_stat_wr = 0;
    endtask

    // Task to test retaining flags
    task test_sr_retain_flags();
        alu_stat = 4'b1100; // Set flags
        alu_stat_wr = 4'b1111; // Enable all flags
        #10; // Wait for clock edge
        if (status !== 4'b1100) 
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] sr_retain_flags failed");
    endtask

    // Task to test ALU flag writes
    task test_alu_flag_write();
        foreach (alu_stat[i]) begin
            alu_stat = 4'b0000; // Clear flags
            alu_stat_wr = 4'b0001 << i; // Enable one flag
            #10; // Wait for clock edge
            if (status[i] !== 1'b1) 
                $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_%0d_write_1 failed", i);
            alu_stat = 4'b0000; // Clear flags
            alu_stat_wr = 4'b0001 << i; // Enable one flag
            #10; // Wait for clock edge
            if (status[i] !== 1'b0) 
                $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_flag_%0d_write_0 failed", i);
        end
    endtask

    // Task to test ALU priority over status register write
    task test_alu_priority_over_sr_write();
        reg_dest_val = 16'hFFFF; // Example value
        reg_dest_wr = 1;
        #10; // Wait for clock edge to allow reg_dest write
        alu_stat = 4'b1111; // Set flags
        alu_stat_wr = 4'b1111; // Enable all flags
        #10; // Wait for clock edge
        if (status !== 4'b1111) 
            $fatal(1, "FAIL: [REQ_STATUS_REGISTER_UPDATE] alu_priority_over_sr_write failed");
        reg_dest_wr = 0;
        alu_stat_wr = 0;
    endtask

endmodule
