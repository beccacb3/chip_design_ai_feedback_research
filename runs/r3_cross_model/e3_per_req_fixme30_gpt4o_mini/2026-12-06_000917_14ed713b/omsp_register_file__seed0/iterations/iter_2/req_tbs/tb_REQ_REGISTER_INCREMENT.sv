module tb_REQ_REGISTER_INCREMENT;

    // Parameters
    localparam NUM_REGS = 16;
    localparam BYTE_WIDTH = 1;
    localparam WORD_WIDTH = 2;

    // DUT signals
    logic [15:0] reg_dest_val;
    logic [15:0] reg_sp_val;
    logic [15:0] pc;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic reg_dest_wr;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;
    logic puc;
    logic mclk;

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

    // Register file instance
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
        .reg_pc_call(1'b0), // Not used in this test
        .reg_sp_val(reg_sp_val),
        .reg_sp_wr(reg_sp_wr),
        .reg_sr_wr(reg_sr_wr),
        .reg_sr_clr(reg_sr_clr),
        .reg_incr(reg_incr)
    );

    // Clock generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk; // 10 time units clock period
    end

    // Test procedure
    initial begin
        // Initialize signals
        puc = 1;
        #10;
        puc = 0; // Release reset

        // Initialize registers to zero
        initialize_registers();

        // Test cases
        test_increment(1, 0, 0, 0, 0, 0, 0, 1); // word_increment_r1
        test_increment(0, 1, 0, 0, 0, 0, 0, 1); // byte_increment_r1
        test_increment(1, 0, 0, 0, 0, 0, 0, 3); // word_increment_r3
        test_increment(0, 1, 0, 0, 0, 0, 0, 3); // byte_increment_r3
        test_increment(1, 0, 0, 0, 0, 0, 0, 4); // word_increment_r4
        test_increment(0, 1, 0, 0, 0, 0, 0, 4); // byte_increment_r4
        test_increment(1, 0, 0, 0, 0, 0, 0, 5); // word_increment_r5
        test_increment(0, 1, 0, 0, 0, 0, 0, 5); // byte_increment_r5
        test_increment(1, 0, 0, 0, 0, 0, 0, 6); // word_increment_r6
        test_increment(0, 1, 0, 0, 0, 0, 0, 6); // byte_increment_r6
        test_increment(1, 0, 0, 0, 0, 0, 0, 7); // word_increment_r7
        test_increment(0, 1, 0, 0, 0, 0, 0, 7); // byte_increment_r7
        test_increment(1, 0, 0, 0, 0, 0, 0, 8); // word_increment_r8
        test_increment(0, 1, 0, 0, 0, 0, 0, 8); // byte_increment_r8
        test_increment(1, 0, 0, 0, 0, 0, 0, 9); // word_increment_r9
        test_increment(0, 1, 0, 0, 0, 0, 0, 9); // byte_increment_r9
        test_increment(1, 0, 0, 0, 0, 0, 0, 10); // word_increment_r10
        test_increment(0, 1, 0, 0, 0, 0, 0, 10); // byte_increment_r10
        test_increment(1, 0, 0, 0, 0, 0, 0, 11); // word_increment_r11
        test_increment(0, 1, 0, 0, 0, 0, 0, 11); // byte_increment_r11
        test_increment(1, 0, 0, 0, 0, 0, 0, 12); // word_increment_r12
        test_increment(0, 1, 0, 0, 0, 0, 0, 12); // byte_increment_r12
        test_increment(1, 0, 0, 0, 0, 0, 0, 13); // word_increment_r13
        test_increment(0, 1, 0, 0, 0, 0, 0, 13); // byte_increment_r13
        test_increment(1, 0, 0, 0, 0, 0, 0, 14); // word_increment_r14
        test_increment(0, 1, 0, 0, 0, 0, 0, 14); // byte_increment_r14
        test_increment(1, 0, 0, 0, 0, 0, 0, 15); // word_increment_r15
        test_increment(0, 1, 0, 0, 0, 0, 0, 15); // byte_increment_r15
        test_increment_wraparound(1); // word_increment_wraparound
        test_increment_wraparound(0); // byte_increment_wraparound
        test_increment_with_sr_clr(); // increment_with_sr_clr

        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

    // Task to initialize registers to zero
    task initialize_registers();
        integer i;
        for (i = 0; i < NUM_REGS; i++) begin
            inst_dest = 16'b1 << i; // Select register
            reg_dest_val = 16'h0000; // Value to write
            reg_dest_wr = 1;
            #10; // Wait for clock edge
        end
    endtask

    // Task to perform increment tests
    task test_increment(
        input logic word_op,
        input logic byte_op,
        input logic reg_sp,
        input logic reg_sr,
        input logic reg_sr_clr,
        input logic reg_incr,
        input logic reg_dest_wr,
        input logic [3:0] reg_index
    );
        logic [15:0] expected_value;
        logic [15:0] actual_value;

        // Setup
        inst_bw = word_op;
        inst_src = 16'b1 << reg_index; // Select register
        reg_dest_val = 16'h0000; // Value to write
        reg_sp_val = 16'h0000; // Stack pointer value
        reg_sp_wr = reg_sp;
        reg_sr_wr = reg_sr;
        reg_sr_clr = reg_sr_clr;
        reg_incr = 1;
        reg_dest_wr = reg_dest_wr;
        #10; // Wait for clock edge

        // Calculate expected value
        if (word_op) begin
            expected_value = (reg_index == 1) ? 16'h0000 : 16'h0002; // Increment by 2 for word, r1 masked to 0
        end else begin
            expected_value = (reg_index == 1) ? 16'h0000 : 16'h0001; // Increment by 1 for byte, r1 masked to 0
        end

        // Check the output
        actual_value = reg_dest;
        if (actual_value !== expected_value) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Expected %h, got %h for reg %0d", expected_value, actual_value, reg_index);
        end
    endtask

    // Task to perform wraparound tests
    task test_increment_wraparound(input logic word_op);
        logic [15:0] expected_value;
        logic [15:0] actual_value;

        // Setup
        inst_bw = word_op;
        inst_src = 16'b1 << 15; // Select r15
        reg_dest_val = 16'hFFFF; // Set to max value
        reg_incr = 1;
        #10; // Wait for clock edge

        // Calculate expected value
        expected_value = (word_op) ? 16'h0000 : 16'h0000; // Wraparound to 0

        // Check the output
        actual_value = reg_dest;
        if (actual_value !== expected_value) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Expected %h, got %h for wraparound on reg 15", expected_value, actual_value);
        end
    endtask

    // Task to test increment with status register clear
    task test_increment_with_sr_clr();
        logic [15:0] expected_value;
        logic [15:0] actual_value;

        // Setup
        inst_bw = 1; // Word operation
        inst_src = 16'b1 << 2; // Select r2 (status register)
        reg_sr_clr = 1; // Clear status register
        reg_incr = 1;
        #10; // Wait for clock edge

        // Check the output
        actual_value = reg_dest;
        expected_value = 16'h0000; // Status register should be cleared
        if (actual_value !== expected_value) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Expected %h, got %h for status register clear", expected_value, actual_value);
        end
    endtask

endmodule
