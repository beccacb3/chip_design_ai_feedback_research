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
        test_register_write(WORD_WIDTH, 16'h1234, 2'b11, 2'b00); // word_write_r1
        test_register_write(BYTE_WIDTH, 16'h12, 2'b11, 2'b00); // byte_write_r1
        test_register_write(WORD_WIDTH, 16'h5678, 2'b00, 2'b01); // word_write_r3
        test_register_write(BYTE_WIDTH, 16'h56, 2'b00, 2'b01); // byte_write_r3
        test_register_write(WORD_WIDTH, 16'h9ABC, 2'b00, 2'b10); // word_write_r4
        test_register_write(BYTE_WIDTH, 16'h9A, 2'b00, 2'b10); // byte_write_r4
        test_register_write(WORD_WIDTH, 16'hDEF0, 2'b00, 2'b11); // word_write_r5
        test_register_write(BYTE_WIDTH, 16'hDE, 2'b00, 2'b11); // byte_write_r5
        test_register_write(WORD_WIDTH, 16'h1357, 2'b00, 2'b100); // word_write_r6
        test_register_write(BYTE_WIDTH, 16'h13, 2'b00, 2'b100); // byte_write_r6
        test_register_write(WORD_WIDTH, 16'h2468, 2'b00, 2'b101); // word_write_r7
        test_register_write(BYTE_WIDTH, 16'h24, 2'b00, 2'b101); // byte_write_r7
        test_register_write(WORD_WIDTH, 16'h89AB, 2'b00, 2'b110); // word_write_r8
        test_register_write(BYTE_WIDTH, 16'h89, 2'b00, 2'b110); // byte_write_r8
        test_register_write(WORD_WIDTH, 16'hCDEF, 2'b00, 2'b111); // word_write_r9
        test_register_write(BYTE_WIDTH, 16'hCD, 2'b00, 2'b111); // byte_write_r9
        test_register_write(WORD_WIDTH, 16'h0123, 2'b00, 2'b1000); // word_write_r10
        test_register_write(BYTE_WIDTH, 16'h01, 2'b00, 2'b1000); // byte_write_r10
        test_register_write(WORD_WIDTH, 16'h4567, 2'b00, 2'b1001); // word_write_r11
        test_register_write(BYTE_WIDTH, 16'h45, 2'b00, 2'b1001); // byte_write_r11
        test_register_write(WORD_WIDTH, 16'h89AB, 2'b00, 2'b1010); // word_write_r12
        test_register_write(BYTE_WIDTH, 16'h89, 2'b00, 2'b1010); // byte_write_r12
        test_register_write(WORD_WIDTH, 16'hCDEF, 2'b00, 2'b1011); // word_write_r13
        test_register_write(BYTE_WIDTH, 16'hCD, 2'b00, 2'b1011); // byte_write_r13
        test_register_write(WORD_WIDTH, 16'h0123, 2'b00, 2'b1100); // word_write_r14
        test_register_write(BYTE_WIDTH, 16'h01, 2'b00, 2'b1100); // byte_write_r14
        test_register_write(WORD_WIDTH, 16'h4567, 2'b00, 2'b1101); // word_write_r15
        test_register_write(BYTE_WIDTH, 16'h45, 2'b00, 2'b1101); // byte_write_r15
        test_byte_write_nonzero_upper_byte(); // byte_write_nonzero_upper_byte
        test_odd_stack_pointer_destination(); // odd_stack_pointer_destination

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

    // Task to test register write
    task test_register_write(input logic width, input logic [15:0] value, input logic [1:0] dest_reg, input logic [1:0] src_reg);
        begin
            inst_bw = width;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_dest = 16'b1 << dest_reg; // one-hot encoding
            inst_src = 16'b1 << src_reg; // one-hot encoding
            #10; // Wait for clock edge
            reg_dest_wr = 0;
            #10; // Additional wait for DUT to settle

            // Check expected behavior
            if (dest_reg == 1) begin // r1 (stack pointer)
                if (reg_dest !== (value & 16'hFFFE)) // Mask bit 0
                    $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] r1 write failed");
            end else begin
                if (inst_bw == BYTE_WIDTH) begin
                    if (reg_dest !== {8'b0, value[7:0]}) // Upper 8 bits zeroed
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] byte write failed for r" + dest_reg);
                end else begin
                    if (reg_dest !== value) // Full 16-bit value
                        $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] word write failed for r" + dest_reg);
                end
            end
        end
    endtask

    // Task to test byte write with non-zero upper byte
    task test_byte_write_nonzero_upper_byte();
        begin
            inst_bw = BYTE_WIDTH;
            reg_dest_val = 16'hABCD; // Upper byte non-zero
            reg_dest_wr = 1;
            inst_dest = 16'b0000000000000001; // Write to r0
            #10; // Wait for clock edge
            reg_dest_wr = 0;
            #10; // Additional wait for DUT to settle

            if (reg_dest !== 16'h00CD) // Upper 8 bits zeroed
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] byte write with non-zero upper byte failed");
        end
    endtask

    // Task to test odd stack pointer destination
    task test_odd_stack_pointer_destination();
        begin
            inst_bw = WORD_WIDTH;
            reg_dest_val = 16'h1234;
            reg_dest_wr = 1;
            inst_dest = 16'b0000000000000010; // Write to r1 (stack pointer)
            #10; // Wait for clock edge
            reg_dest_wr = 0;
            #10; // Additional wait for DUT to settle

            if (reg_dest !== (16'h1234 & 16'hFFFE)) // Mask bit 0
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] odd stack pointer destination failed");
        end
    endtask

endmodule
