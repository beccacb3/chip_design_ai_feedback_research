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
        forever #5 mclk = ~mclk; // 100MHz clock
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
        test_increment(1, 0, 0, 0, 0, 0, 0, 1); // byte_increment_r1
        test_increment(0, 1, 0, 0, 0, 0, 0, 1); // word_increment_r1
        test_increment(1, 0, 0, 0, 0, 0, 0, 3); // byte_increment_r3
        test_increment(0, 1, 0, 0, 0, 0, 0, 3); // word_increment_r3
        test_increment(1, 0, 0, 0, 0, 0, 0, 4); // byte_increment_r4
        test_increment(0, 1, 0, 0, 0, 0, 0, 4); // word_increment_r4
        test_increment(1, 0, 0, 0, 0, 0, 0, 5); // byte_increment_r5
        test_increment(0, 1, 0, 0, 0, 0, 0, 5); // word_increment_r5
        test_increment(1, 0, 0, 0, 0, 0, 0, 6); // byte_increment_r6
        test_increment(0, 1, 0, 0, 0, 0, 0, 6); // word_increment_r6
        test_increment(1, 0, 0, 0, 0, 0, 0, 7); // byte_increment_r7
        test_increment(0, 1, 0, 0, 0, 0, 0, 7); // word_increment_r7
        test_increment(1, 0, 0, 0, 0, 0, 0, 8); // byte_increment_r8
        test_increment(0, 1, 0, 0, 0, 0, 0, 8); // word_increment_r8
        test_increment(1, 0, 0, 0, 0, 0, 0, 9); // byte_increment_r9
        test_increment(0, 1, 0, 0, 0, 0, 0, 9); // word_increment_r9
        test_increment(1, 0, 0, 0, 0, 0, 0, 10); // byte_increment_r10
        test_increment(0, 1, 0, 0, 0, 0, 0, 10); // word_increment_r10
        test_increment(1, 0, 0, 0, 0, 0, 0, 11); // byte_increment_r11
        test_increment(0, 1, 0, 0, 0, 0, 0, 11); // word_increment_r11
        test_increment(1, 0, 0, 0, 0, 0, 0, 12); // byte_increment_r12
        test_increment(0, 1, 0, 0, 0, 0, 0, 12); // word_increment_r12
        test_increment(1, 0, 0, 0, 0, 0, 0, 13); // byte_increment_r13
        test_increment(0, 1, 0, 0, 0, 0, 0, 13); // word_increment_r13
        test_increment(1, 0, 0, 0, 0, 0, 0, 14); // byte_increment_r14
        test_increment(0, 1, 0, 0, 0, 0, 0, 14); // word_increment_r14
        test_increment(1, 0, 0, 0, 0, 0, 0, 15); // byte_increment_r15
        test_increment(0, 1, 0, 0, 0, 0, 0, 15); // word_increment_r15
        test_increment_wraparound(1); // byte_increment_wraparound
        test_increment_wraparound(0); // word_increment_wraparound
        test_increment_with_sr_clr(); // increment_with_sr_clr

        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

    // Task to initialize registers to zero
    task initialize_registers();
        integer i;
        begin
            for (i = 0; i < NUM_REGS; i++) begin
                inst_bw = 1; // Byte operation
                inst_src = 16'b1 << i; // Select register
                reg_dest_val = 16'h0000; // Value to write
                reg_dest_wr = 1; // Enable write
                @(posedge mclk);
                reg_dest_wr = 0; // Disable write
                @(posedge mclk); // Wait for next clock edge
            end
        end
    endtask

    // Task to perform increment tests
    task test_increment(logic byte_op, logic word_op, logic sr_clr, logic reg_incr_val, logic reg_sp_wr_val, logic reg_dest_wr_val, logic reg_sr_wr_val, int reg_num);
        reg [15:0] expected_value;
        begin
            // Setup
            inst_bw = byte_op;
            inst_src = 16'b1 << reg_num; // Select register
            reg_incr = 1;
            reg_sp_wr = reg_sp_wr_val;
            reg_dest_wr = reg_dest_wr_val;
            reg_sr_wr = reg_sr_wr_val;
            reg_dest_val = 16'h0000; // No value to write
            alu_stat = 4'b0000; // No ALU status
            alu_stat_wr = 4'b0000; // No ALU status write;

            // Wait for clock edge
            @(posedge mclk);
            reg_dest_wr = 1; // Enable write to destination register
            @(posedge mclk);
            reg_dest_wr = 0; // Disable write

            // Initialize expected value
            if (reg_num == 1) begin
                expected_value = 16'h0001; // r1 starts at 0, increment by 1
            end else begin
                expected_value = 16'h0000; // Other registers start at 0
            end

            // Wait for clock edge to perform increment
            @(posedge mclk);
            if (reg_num == 1) begin
                expected_value = expected_value + (byte_op ? BYTE_WIDTH : WORD_WIDTH);
            end else if (reg_num == 0) begin
                expected_value = pc; // r0 reflects PC
            end else begin
                expected_value = expected_value + (byte_op ? BYTE_WIDTH : WORD_WIDTH);
            end

            // Sample output
            @(posedge mclk);
            if (reg_dest !== expected_value) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Expected reg_dest[%0d] = %h, got %h", reg_num, expected_value, reg_dest);
            end
        end
    endtask

    // Task to test wraparound behavior
    task test_increment_wraparound(logic byte_op);
        reg [15:0] expected_value;
        begin
            inst_bw = byte_op;
            inst_src = 16'b1 << 1; // Select r1
            reg_incr = 1;
            puc = 1; #10; puc = 0; // Release reset

            // Initialize r1 to max value
            expected_value = 16'hFFFF; // Max value for wraparound
            @(posedge mclk);
            reg_dest_wr = 1; // Enable write to destination register
            @(posedge mclk);
            reg_dest_wr = 0; // Disable write

            // Check wraparound
            @(posedge mclk);
            if (reg_dest !== 16'h0000) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Expected wraparound for r1, got %h", reg_dest);
            end
        end
    endtask

    // Task to test increment with status register clear
    task test_increment_with_sr_clr();
        reg [15:0] expected_value;
        begin
            inst_bw = 1; // Byte operation
            inst_src = 16'b0000000000000010; // Select r2 (status register)
            reg_sr_clr = 1; // Clear status register
            reg_incr = 1;
            puc = 1; #10; puc = 0; // Release reset

            // Initialize r2 to 0
            expected_value = 16'h0000; // Status register starts at 0
            @(posedge mclk);
            reg_sr_clr = 0; // Disable clear
            @(posedge mclk);

            // Check expected value
            if (status !== expected_value[3:0]) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] Expected status = %b, got %b", expected_value[3:0], status);
            end
        end
    endtask

endmodule
