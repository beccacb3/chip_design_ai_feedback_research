module tb_REQ_DEST_REGISTER_WRITE;

    // Parameters
    localparam NUM_REGS = 16;
    localparam BYTE_WIDTH = 1;
    localparam WORD_WIDTH = 0;

    // DUT signals
    logic cpuoff, gie, oscoff, pc_sw_wr, reg_dest_wr, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
    logic [15:0] pc_sw, reg_dest, reg_src, pc, reg_dest_val, reg_sp_val, inst_dest, inst_src;
    logic [3:0] alu_stat, alu_stat_wr, status;
    logic inst_bw, puc, reg_pc_call;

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
    logic mclk;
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

        // Test cases
        test_register_write(WORD_WIDTH, 16'h1234, 2, 1); // word_write_r1
        test_register_write(BYTE_WIDTH, 16'h12, 1, 1);   // byte_write_r1
        test_register_write(WORD_WIDTH, 16'h5678, 4, 0); // word_write_r3
        test_register_write(BYTE_WIDTH, 16'h56, 4, 0);   // byte_write_r3
        test_register_write(WORD_WIDTH, 16'h9ABC, 5, 0); // word_write_r4
        test_register_write(BYTE_WIDTH, 16'h9A, 5, 0);   // byte_write_r4
        test_register_write(WORD_WIDTH, 16'hDEF0, 6, 0); // word_write_r5
        test_register_write(BYTE_WIDTH, 16'hDE, 6, 0);   // byte_write_r5
        test_register_write(WORD_WIDTH, 16'h1111, 7, 0); // word_write_r6
        test_register_write(BYTE_WIDTH, 16'h11, 7, 0);   // byte_write_r6
        test_register_write(WORD_WIDTH, 16'h2222, 8, 0); // word_write_r7
        test_register_write(BYTE_WIDTH, 16'h22, 8, 0);   // byte_write_r7
        test_register_write(WORD_WIDTH, 16'h3333, 9, 0); // word_write_r8
        test_register_write(BYTE_WIDTH, 16'h33, 9, 0);   // byte_write_r8
        test_register_write(WORD_WIDTH, 16'h4444, 10, 0);// word_write_r9
        test_register_write(BYTE_WIDTH, 16'h44, 10, 0);  // byte_write_r9
        test_register_write(WORD_WIDTH, 16'h5555, 11, 0);// word_write_r10
        test_register_write(BYTE_WIDTH, 16'h55, 11, 0);  // byte_write_r10
        test_register_write(WORD_WIDTH, 16'h6666, 12, 0);// word_write_r11
        test_register_write(BYTE_WIDTH, 16'h66, 12, 0);  // byte_write_r11
        test_register_write(WORD_WIDTH, 16'h7777, 13, 0);// word_write_r12
        test_register_write(BYTE_WIDTH, 16'h77, 13, 0);  // byte_write_r12
        test_register_write(WORD_WIDTH, 16'h8888, 14, 0);// word_write_r13
        test_register_write(BYTE_WIDTH, 16'h88, 14, 0);  // byte_write_r13
        test_register_write(WORD_WIDTH, 16'h9999, 15, 0);// word_write_r14
        test_register_write(BYTE_WIDTH, 16'h99, 15, 0);  // byte_write_r14
        test_register_write(WORD_WIDTH, 16'hAAAA, 15, 0);// word_write_r15
        test_register_write(BYTE_WIDTH, 16'hAA, 15, 0);  // byte_write_r15
        test_nonzero_upper_byte(); // byte_write_nonzero_upper_byte
        test_odd_stack_pointer();   // odd_stack_pointer_destination

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

    // Task to test register write
    task test_register_write(input logic width, input logic [15:0] value, input int reg_num, input logic is_sp);
        logic [15:0] expected_value;
        begin
            // Prepare inputs
            inst_bw = width;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_dest = 16'b1 << reg_num; // One-hot encoding
            reg_sp_val = 16'h0000; // Default SP value
            if (is_sp) begin
                reg_sp_val[0] = 0; // Mask bit 0 for stack pointer
            end

            // Wait for clock edge
            @(posedge mclk);
            // Determine expected value
            if (is_sp) begin
                expected_value = reg_sp_val & 16'hFFFE; // Mask bit 0
                if (reg_num == 1) begin
                    // Check stack pointer
                    if (reg_dest !== expected_value) begin
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Stack pointer write failed");
                    end
                end
            end else begin
                // Check general register write
                if (width == BYTE_WIDTH) begin
                    expected_value = {8'b0, value[7:0]}; // Zero upper 8 bits
                    if (reg_dest !== expected_value) begin
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Byte write failed for reg %0d", reg_num);
                    end
                end else begin
                    expected_value = value; // Full 16-bit value
                    if (reg_dest !== expected_value) begin
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Word write failed for reg %0d", reg_num);
                    end
                end
            end

            // Reset write enable
            reg_dest_wr = 0;
        end
    endtask

    // Task to test non-zero upper byte write
    task test_nonzero_upper_byte();
        begin
            inst_bw = BYTE_WIDTH;
            reg_dest_val = 16'hFF12; // Non-zero upper byte
            reg_dest_wr = 1;
            inst_dest = 16'b1 << 2; // Write to r2

            // Wait for clock edge
            @(posedge mclk);
            if (reg_dest !== 16'h0002) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Non-zero upper byte write failed");
            end

            reg_dest_wr = 0;
        end
    endtask

    // Task to test odd stack pointer destination
    task test_odd_stack_pointer();
        begin
            inst_bw = BYTE_WIDTH;
            reg_dest_val = 16'h1234; // Any value
            reg_dest_wr = 1;
            inst_dest = 16'b1 << 1; // Write to r1 (stack pointer)

            // Wait for clock edge
            @(posedge mclk);
            if (reg_dest !== (reg_dest_val & 16'hFFFE)) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Odd stack pointer write failed");
            end

            reg_dest_wr = 0;
        end
    endtask

endmodule
