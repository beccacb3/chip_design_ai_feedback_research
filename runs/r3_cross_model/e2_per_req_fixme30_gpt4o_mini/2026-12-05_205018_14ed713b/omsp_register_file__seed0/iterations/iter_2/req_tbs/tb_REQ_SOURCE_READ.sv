module tb_REQ_SOURCE_READ;

    // Parameters
    localparam NUM_REGS = 16;
    localparam ADDR_WIDTH = 4;

    // DUT signals
    logic [15:0] pc;
    logic puc;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic mclk;
    logic reg_dest_wr;
    logic [15:0] reg_dest_val;
    logic reg_pc_call;
    logic reg_sp_wr;
    logic [15:0] reg_sp_val;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;

    // DUT outputs
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic scg1;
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

        // Initialize registers
        initialize_registers();

        // Test cases
        test_read_registers();
        test_read_with_sr_clr();

        // If all tests pass
        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end

    // Task to initialize registers
    task initialize_registers();
        for (int i = 0; i < NUM_REGS; i++) begin
            reg_dest_val = 16'h0000 + i; // Assigning values for testing
            reg_dest_wr = 1; // Enable write
            inst_dest = 1 << i; // Select register
            #10; // Wait for clock edge
            reg_dest_wr = 0; // Disable write
        end
    endtask

    // Task to test reading registers
    task test_read_registers();
        logic [15:0] expected_value;

        // Test reading r0 (PC)
        pc = 16'h000A; // Set PC value
        inst_src = 16'b0000000000000001; // Select r0
        #10; // Wait for clock edge
        expected_value = pc; // r0 should reflect PC
        check_reg_src(expected_value);

        // Test reading r2 (status register)
        inst_src = 16'b0000000000000100; // Select r2
        #10; // Wait for clock edge
        expected_value = 16'h0002; // Assuming r2 was initialized to 2
        check_reg_src(expected_value);

        // Test reading r15
        inst_src = 16'b1000000000000000; // Select r15
        #10; // Wait for clock edge
        expected_value = 16'h000F; // Assuming r15 was initialized to 15
        check_reg_src(expected_value);

        // Test reading other registers
        for (int i = 1; i < 15; i++) begin
            inst_src = 1 << i; // Select r1 to r14
            #10; // Wait for clock edge
            expected_value = 16'h0000 + i; // Assuming r1 to r14 were initialized
            check_reg_src(expected_value);
        end
    endtask

    // Task to test reading with status register clear
    task test_read_with_sr_clr();
        logic [15:0] expected_value;

        // Clear status register
        reg_sr_clr = 1;
        inst_src = 16'b0000000000000100; // Select r2
        #10; // Wait for clock edge
        expected_value = 16'h0000; // Assuming r2 is cleared to 0
        check_reg_src(expected_value);
        reg_sr_clr = 0; // Release clear
    endtask

    // Task to check reg_src output
    task check_reg_src(logic [15:0] expected);
        #1; // Small delay to ensure output is stable
        if (reg_src !== expected) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] Expected reg_src = %h, got %h", expected, reg_src);
        end
    endtask

endmodule
