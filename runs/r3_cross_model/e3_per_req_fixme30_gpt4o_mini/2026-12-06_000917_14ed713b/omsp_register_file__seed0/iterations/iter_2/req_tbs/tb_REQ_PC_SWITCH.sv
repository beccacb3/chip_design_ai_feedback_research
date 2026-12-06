module tb_REQ_PC_SWITCH;

    // Parameters
    localparam CLK_PERIOD = 10;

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
        forever #(CLK_PERIOD / 2) mclk = ~mclk;
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #CLK_PERIOD;
        puc = 0;

        // Test scenarios
        test_pc_write_active();
        test_pc_call_active();
        test_pc_write_byte_mode();
        test_pc_write_word_mode();

        // If all tests pass
        $display("PASS: [REQ_PC_SWITCH]");
        $finish;
    end

    // Task to test PC write active
    task test_pc_write_active();
        reg_dest_val = 16'h1234; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 0; // Word mode
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != reg_dest_val) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val on PC write active");
        if (!pc_sw_wr) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC write active");

        // Reset write enable
        reg_dest_wr = 0;
    endtask

    // Task to test PC call active
    task test_pc_call_active();
        reg_dest_val = 16'h5678; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_pc_call = 1; // Indicate CALL instruction
        reg_dest_wr = 1;
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != reg_dest_val) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val on PC call active");
        if (!pc_sw_wr) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC call active");

        // Reset write enable
        reg_dest_wr = 0;
        reg_pc_call = 0;
    endtask

    // Task to test PC write in byte mode
    task test_pc_write_byte_mode();
        reg_dest_val = 16'hABCD; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 1; // Byte mode
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != {8'h00, reg_dest_val[7:0]}) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match lower byte of reg_dest_val in byte mode");
        if (!pc_sw_wr) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC write in byte mode");

        // Reset write enable
        reg_dest_wr = 0;
    endtask

    // Task to test PC write in word mode
    task test_pc_write_word_mode();
        reg_dest_val = 16'hDEAD; // Value to write
        inst_dest = 16'h0001; // r0 (PC)
        reg_dest_wr = 1;
        inst_bw = 0; // Word mode
        #CLK_PERIOD;

        // Check outputs
        if (pc_sw != reg_dest_val) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw should match reg_dest_val in word mode");
        if (!pc_sw_wr) 
            $fatal(1, "FAIL: [REQ_PC_SWITCH] pc_sw_wr should be asserted on PC write in word mode");

        // Reset write enable
        reg_dest_wr = 0;
    endtask

endmodule
