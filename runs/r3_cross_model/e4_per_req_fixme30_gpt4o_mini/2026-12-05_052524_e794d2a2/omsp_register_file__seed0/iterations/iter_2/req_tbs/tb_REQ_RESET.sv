module tb_REQ_RESET;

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

    // DUT instance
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
        puc = 0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        reg_dest_val = 16'b0;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'b0;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        pc = 16'b0; // Initialize PC to 0

        // Test case 1: puc asserted
        assert_reset();

        // Test case 2: puc with destination write
        write_to_register(0, 16'hABCD); // Write to r0
        assert_register_value(0, 16'hABCD);

        // Reset again
        assert_reset();

        // Test case 3: puc with status register write
        write_status_register(4'b1010, 4'b1111); // Set some flags
        assert_reset();

        // If all checks pass
        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Task to assert reset and check all registers are zero
    task assert_reset();
        puc = 1;
        #10; // Wait for clock edge
        puc = 0;
        #10; // Wait for clock edge
        check_registers_zero();
    endtask

    // Task to write to a destination register
    task write_to_register(int reg_num, logic [15:0] value);
        puc = 1;
        #10; // Wait for clock edge
        puc = 0;
        #10; // Wait for clock edge

        reg_dest_val = value;
        inst_dest = 1 << reg_num; // One-hot encoding for destination
        reg_dest_wr = 1;
        #10; // Wait for clock edge
        reg_dest_wr = 0;
    endtask

    // Task to write to the status register
    task write_status_register(logic [3:0] alu_stat_val, logic [3:0] alu_stat_wr_val);
        puc = 1;
        #10; // Wait for clock edge
        puc = 0;
        #10; // Wait for clock edge;

        reg_sr_wr = 1;
        alu_stat = alu_stat_val; // Set some flags
        alu_stat_wr = alu_stat_wr_val; // Enable all status updates
        #10; // Wait for clock edge
        reg_sr_wr = 0;
    endtask

    // Task to check all registers are zero
    task check_registers_zero();
        // Check registers r1 to r15
        for (int i = 1; i < NUM_REGS; i++) begin
            inst_dest = 1 << i; // One-hot encoding
            #10; // Wait for clock edge
            if (reg_dest !== 16'b0) begin
                $fatal(1, "FAIL: [REQ_RESET] r%d should be 0 after puc, but got %h", i, reg_dest);
            end
        end

        // Check status register
        if (status !== 4'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] status register should be 0 after puc, but got %b", status);
        end

        // Check r0 reflects pc
        if (reg_dest !== 16'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] r0 should be 0 after puc, but got %h", reg_dest);
        end
    endtask

    // Task to assert register value
    task assert_register_value(int reg_num, logic [15:0] expected_value);
        inst_dest = 1 << reg_num; // One-hot encoding
        #10; // Wait for clock edge
        if (reg_dest !== expected_value) begin
            $fatal(1, "FAIL: [REQ_RESET] r%d should be %h after write, but got %h", reg_num, expected_value, reg_dest);
        end
    endtask

endmodule
