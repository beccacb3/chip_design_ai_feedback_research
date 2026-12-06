module tb_REQ_DESTINATION_READ;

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
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;

        // Initialize registers
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        pc = 16'h0000;
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 0;

        // Test cases for reading destination registers
        test_read_dest(0, 16'h0000); // Read r0
        test_read_dest(2, 16'h0000); // Read r2
        test_read_dest(15, 16'h0000); // Read r15
        test_read_dest(1, 16'h0000); // Read r1
        test_read_dest(3, 16'h0000); // Read r3
        test_read_dest(4, 16'h0000); // Read r4
        test_read_dest(5, 16'h0000); // Read r5
        test_read_dest(6, 16'h0000); // Read r6
        test_read_dest(7, 16'h0000); // Read r7
        test_read_dest(8, 16'h0000); // Read r8
        test_read_dest(9, 16'h0000); // Read r9
        test_read_dest(10, 16'h0000); // Read r10
        test_read_dest(11, 16'h0000); // Read r11
        test_read_dest(12, 16'h0000); // Read r12
        test_read_dest(13, 16'h0000); // Read r13
        test_read_dest(14, 16'h0000); // Read r14

        // If all tests pass
        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

    // Task to test reading destination registers
    task test_read_dest(input int reg_index, input logic [15:0] expected_value);
        logic [15:0] inst_dest_temp;
        begin
            // Set the instruction destination
            inst_dest_temp = 16'b1 << reg_index; // One-hot encoding
            inst_dest = inst_dest_temp;

            // Write to the register to set expected value
            reg_dest_val = expected_value;
            reg_dest_wr = 1;
            #10; // Wait for the write to settle
            reg_dest_wr = 0;

            // Read back the value
            #10; // Wait for the read to settle
            if (reg_dest !== expected_value) begin
                $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected reg_dest to be %h, got %h", expected_value, reg_dest);
            end
        end
    endtask

endmodule
