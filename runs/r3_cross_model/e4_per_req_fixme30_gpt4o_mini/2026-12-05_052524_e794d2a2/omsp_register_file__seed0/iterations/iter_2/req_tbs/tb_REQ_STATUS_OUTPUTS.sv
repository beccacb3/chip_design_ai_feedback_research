module tb_REQ_STATUS_OUTPUTS;

    // Parameters
    localparam NUM_REGS = 16;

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
        test_status_flags_output();
        test_gie_output_set();
        test_cpuoff_output_set();
        test_oscoff_output_set();
        test_scg1_output_set();
        test_gie_output_clear();
        test_cpuoff_output_clear();
        test_oscoff_output_clear();
        test_scg1_output_clear();
        test_cpuoff_immediate_write();

        $display("PASS: [REQ_STATUS_OUTPUTS]");
        $finish;
    end

    // Task to test status flags output
    task test_status_flags_output();
        alu_stat = 4'b0001; // Set carry
        alu_stat_wr = 4'b1111; // Write all status flags
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (status !== 4'b0001) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] status flags output mismatch");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test GIE output set
    task test_gie_output_set();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b1000; // Set GIE
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (gie !== 1) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] GIE output not set correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test CPUOFF output set
    task test_cpuoff_output_set();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (cpuoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] CPUOFF output not set correctly");

        // Set CPUOFF
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0001; // Write CPUOFF
        #10; // Wait for clock edge
        if (cpuoff !== 1) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] CPUOFF output not set correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test OSCOFF output set
    task test_oscoff_output_set();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (oscoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] OSCOFF output not set correctly");

        // Set OSCOFF
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0010; // Write OSCOFF
        #10; // Wait for clock edge
        if (oscoff !== 1) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] OSCOFF output not set correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test SCG1 output set
    task test_scg1_output_set();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (scg1 !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] SCG1 output not set correctly");

        // Set SCG1
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0100; // Write SCG1
        #10; // Wait for clock edge
        if (scg1 !== 1) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] SCG1 output not set correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test GIE output clear
    task test_gie_output_clear();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (gie !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] GIE output not cleared correctly");

        // Clear GIE
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b1000; // Clear GIE
        #10; // Wait for clock edge
        if (gie !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] GIE output not cleared correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test CPUOFF output clear
    task test_cpuoff_output_clear();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (cpuoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] CPUOFF output not cleared correctly");

        // Clear CPUOFF
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // Clear CPUOFF
        #10; // Wait for clock edge
        if (cpuoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] CPUOFF output not cleared correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test OSCOFF output clear
    task test_oscoff_output_clear();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (oscoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] OSCOFF output not cleared correctly");

        // Clear OSCOFF
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // Clear OSCOFF
        #10; // Wait for clock edge
        if (oscoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] OSCOFF output not cleared correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test SCG1 output clear
    task test_scg1_output_clear();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (scg1 !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] SCG1 output not cleared correctly");

        // Clear SCG1
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // Clear SCG1
        #10; // Wait for clock edge
        if (scg1 !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] SCG1 output not cleared correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

    // Task to test CPUOFF immediate write
    task test_cpuoff_immediate_write();
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0000; // No write
        reg_sr_wr = 1; // Enable status register write
        #10; // Wait for clock edge
        if (cpuoff !== 0) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] CPUOFF output not set correctly");

        // Immediate write to CPUOFF
        reg_sr_wr = 1;
        alu_stat = 4'b0000; // No flags
        alu_stat_wr = 4'b0001; // Set CPUOFF
        #10; // Wait for clock edge
        if (cpuoff !== 1) 
            $fatal(1, "FAIL: [REQ_STATUS_OUTPUTS] CPUOFF output not set correctly");

        // Reset for next test
        reg_sr_wr = 0;
    endtask

endmodule
