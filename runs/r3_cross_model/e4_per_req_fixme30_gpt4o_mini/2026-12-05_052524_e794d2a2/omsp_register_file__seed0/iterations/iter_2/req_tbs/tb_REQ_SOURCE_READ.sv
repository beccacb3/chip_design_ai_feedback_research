module tb_REQ_SOURCE_READ;

    // Parameters
    localparam NUM_REGS = 16;
    localparam ADDR_WIDTH = 16;

    // DUT signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [ADDR_WIDTH-1:0] pc_sw;
    logic pc_sw_wr;
    logic [ADDR_WIDTH-1:0] reg_dest;
    logic [ADDR_WIDTH-1:0] reg_src;
    logic scg1;
    logic [3:0] status;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [ADDR_WIDTH-1:0] inst_dest;
    logic [ADDR_WIDTH-1:0] inst_src;
    logic mclk;
    logic [ADDR_WIDTH-1:0] pc;
    logic puc;
    logic [ADDR_WIDTH-1:0] reg_dest_val;
    logic reg_dest_wr;
    logic reg_pc_call;
    logic [ADDR_WIDTH-1:0] reg_sp_val;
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
        puc = 1;
        #20; // Extended reset duration
        puc = 0; // Release reset

        // Test cases
        test_read_r0();
        test_read_r2();
        test_read_r15();
        test_read_with_sr_clr();
        test_read_r1();
        test_read_r3();
        test_read_r4();
        test_read_r5();
        test_read_r6();
        test_read_r7();
        test_read_r8();
        test_read_r9();
        test_read_r10();
        test_read_r11();
        test_read_r12();
        test_read_r13();
        test_read_r14();

        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end

    // Task to read from a specific register
    task read_register(logic [NUM_REGS-1:0] inst_src_in, logic [ADDR_WIDTH-1:0] expected_value);
        begin
            inst_src = inst_src_in;
            #10; // Wait for DUT to process
            if (reg_src !== expected_value) begin
                $fatal(1, "FAIL: [REQ_SOURCE_READ] Expected reg_src = %h, got %h", expected_value, reg_src);
            end
        end
    endtask

    // Test cases
    task test_read_r0();
        begin
            pc = 16'h1234; // Set PC value
            #10; // Allow time for DUT to update r0
            read_register(16'b0000000000000001, pc); // Read r0
        end
    endtask

    task test_read_r2();
        begin
            reg_dest_val = 16'hABCD; // Set value for r2
            reg_dest_wr = 1;
            inst_dest = 16'b0000000000000010; // Write to r2
            #10;
            reg_dest_wr = 0; // Disable write
            #10; // Allow time for DUT to process
            read_register(16'b0000000000000010, 16'hABCD); // Read r2
        end
    endtask

    task test_read_r15();
        begin
            read_register(16'b0000000000001111, 16'h0000); // Read r15 (initially 0)
        end
    endtask

    task test_read_with_sr_clr();
        begin
            reg_sr_clr = 1; // Assert clear
            #10; // Allow time for DUT to process
            reg_sr_clr = 0; // Deassert clear
            #10; // Allow time for DUT to process
            read_register(16'b0000000000000010, 16'h0000); // Read r2 after clear
        end
    endtask

    task test_read_r1();
        begin
            read_register(16'b0000000000000001, 16'h0000); // Read r1 (initially 0)
        end
    endtask

    task test_read_r3();
        begin
            read_register(16'b0000000000000100, 16'h0000); // Read r3 (initially 0)
        end
    endtask

    task test_read_r4();
        begin
            read_register(16'b0000000000001000, 16'h0000); // Read r4 (initially 0)
        end
    endtask

    task test_read_r5();
        begin
            read_register(16'b0000000000010000, 16'h0000); // Read r5 (initially 0)
        end
    endtask

    task test_read_r6();
        begin
            read_register(16'b0000000000100000, 16'h0000); // Read r6 (initially 0)
        end
    endtask

    task test_read_r7();
        begin
            read_register(16'b0000000001000000, 16'h0000); // Read r7 (initially 0)
        end
    endtask

    task test_read_r8();
        begin
            read_register(16'b0000000010000000, 16'h0000); // Read r8 (initially 0)
        end
    endtask

    task test_read_r9();
        begin
            read_register(16'b0000000100000000, 16'h0000); // Read r9 (initially 0)
        end
    endtask

    task test_read_r10();
        begin
            read_register(16'b0000001000000000, 16'h0000); // Read r10 (initially 0)
        end
    endtask

    task test_read_r11();
        begin
            read_register(16'b0000010000000000, 16'h0000); // Read r11 (initially 0)
        end
    endtask

    task test_read_r12();
        begin
            read_register(16'b0000100000000000, 16'h0000); // Read r12 (initially 0)
        end
    endtask

    task test_read_r13();
        begin
            read_register(16'b0001000000000000, 16'h0000); // Read r13 (initially 0)
        end
    endtask

    task test_read_r14();
        begin
            read_register(16'b0010000000000000, 16'h0000); // Read r14 (initially 0)
        end
    endtask

endmodule
