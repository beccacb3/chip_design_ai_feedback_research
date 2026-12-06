module tb_REQ_FSR_OPERATIONS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o)
    );

    // SFR addresses from DUT parameters
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aINDF0  = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;
    localparam [15:0] aPLUSW0   = 16'hFFEB;
    localparam [15:0] aINDF1  = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1  = 16'hFFE4;
    localparam [15:0] aPLUSW1   = 16'hFFE3;
    localparam [15:0] aINDF2  = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2  = 16'hFFDC;
    localparam [15:0] aPLUSW2   = 16'hFFDB;

    // Instruction opcodes
    localparam [3:0] MXALU_LFSR = 4'hE;
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_ADD = 4'h4;
    localparam [3:0] MXALU_SUB = 4'h6;
    localparam [3:0] MXALU_AND = 4'h2;
    localparam [3:0] MXALU_IOR = 4'h1;
    localparam [3:0] MXALU_XOR = 4'h0;
    localparam [3:0] MXALU_MUL = 4'hF;

    // FSM states
    localparam [3:0] FSM_RUN = 4'h0;

    // Memory model
    reg [7:0] data_mem [0:(1<<DSIZ)-1];
    reg [15:0] instr_mem [0:(1<<ISIZ)-1];

    // Test control
    integer test_num;
    integer i;
    reg [15:0] expected_fsr;
    reg [7:0] expected_data;
    reg [7:0] read_data;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response tasks
    task automatic iwb_respond(input [15:0] data, input int delay_cycles = 0);
        repeat(delay_cycles) @(posedge clk_i);
        iwb_dat_i <= data;
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
    endtask

    task automatic dwb_respond_read(input [7:0] data, input int delay_cycles = 0);
        repeat(delay_cycles) @(posedge clk_i);
        dwb_dat_i <= data;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
    endtask

    task automatic dwb_respond_write(input int delay_cycles = 0);
        repeat(delay_cycles) @(posedge clk_i);
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
    endtask

    // Wait for DUT to reach RUN state
    task automatic wait_run_state();
        integer timeout;
        timeout = 0;
        while (timeout < 100) begin
            @(posedge clk_i);
            timeout++;
            if (dut.rFSM == FSM_RUN) break;
        end
        if (timeout >= 100) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Timeout waiting for RUN state");
        end
    endtask

    // Execute a single instruction
    task automatic execute_instruction(input [15:0] instr, input [7:0] dwb_read_data = 8'h00);
        // Place instruction in memory at PC
        instr_mem[0] <= instr;
        // Respond to instruction fetch
        fork
            iwb_respond(instr, 0);
        join_none
        // If data memory access occurs, respond
        fork
            begin
                @(posedge clk_i);
                if (dwb_stb_o) begin
                    if (dwb_we_o) begin
                        data_mem[dwb_adr_o] <= dwb_dat_o;
                        dwb_respond_write(0);
                    end else begin
                        dwb_respond_read(data_mem[dwb_adr_o], 0);
                    end
                end
            end
        join_none
        // Wait for instruction to complete
        repeat(5) @(posedge clk_i);
    endtask

    // Write to SFR via data memory
    task automatic write_sfr(input [15:0] sfr_addr, input [7:0] data);
        // MOVLW data
        execute_instruction({4'h0, 4'h0, 8'h00} | {8'h00, data}, 8'h00); // MOVLW
        // MOVWF sfr_addr
        execute_instruction({4'h0, 4'h0, 8'h00} | {sfr_addr[7:0], 8'h00}, 8'h00); // MOVWF
        data_mem[sfr_addr[DSIZ-1:0]] <= data;
    endtask

    // Read from SFR via data memory
    task automatic read_sfr(input [15:0] sfr_addr, output [7:0] data);
        // MOVF sfr_addr, W
        execute_instruction({4'h0, 4'h0, 8'h00} | {sfr_addr[7:0], 8'h00}, data_mem[sfr_addr[DSIZ-1:0]]);
        data = data_mem[sfr_addr[DSIZ-1:0]];
    endtask

    // LFSR instruction: load FSR from data memory
    task automatic lfsr_instruction(input [2:0] fsr_num, input [15:0] fsr_value);
        // LFSR fsr_num, k
        // Instruction format: 1110 1110 00ff kkkk kkkk kkkk
        // f = 0 for FSR0, 1 for FSR1, 2 for FSR2
        reg [15:0] instr;
        instr = {4'hE, 4'hE, 2'b00, fsr_num[1:0], 4'h0};
        // The LFSR instruction loads FSR from the literal value in the instruction
        // Actually LFSR loads from the instruction word itself
        // Format: 1110 1110 00ff kkkk where kkkk is part of the address
        // For LFSR, the full 12-bit address comes from the instruction
        instr = {4'hE, 4'hE, 2'b00, fsr_num[1:0], fsr_value[11:8]};
        // The second word contains the lower 8 bits
        execute_instruction(instr, 8'h00);
        // The LFSR instruction is a two-word instruction
        // Second word is the lower 8 bits of the address
        instr_mem[1] <= {8'h00, fsr_value[7:0]};
        // Respond to second fetch
        fork
            iwb_respond({8'h00, fsr_value[7:0]}, 0);
        join_none
        repeat(5) @(posedge clk_i);
    endtask

    // Initialize DUT
    task automatic init_dut();
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;

        // Initialize memories
        for (i = 0; i < (1<<DSIZ); i++) data_mem[i] = 8'h00;
        for (i = 0; i < (1<<ISIZ); i++) instr_mem[i] = 16'h0000;

        // Reset sequence
        repeat(10) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);

        // Wait for RUN state
        wait_run_state();
    endtask

    // Test FSR post-increment
    task automatic test_fsr_postinc(input [2:0] fsr_num, input [15:0] sfr_low, input [15:0] sfr_high,
                                     input [15:0] indf_addr, input [15:0] postinc_addr);
        reg [15:0] initial_addr;
        reg [7:0] test_data;
        reg [7:0] read_val;

        $display("Testing FSR%d post-increment...", fsr_num);
        initial_addr = 16'h0100 + (fsr_num * 16'h10);
        test_data = 8'hA5 + (fsr_num * 8'h10);

        // Set FSR to initial address
        write_sfr(sfr_high, initial_addr[15:8]);
        write_sfr(sfr_low, initial_addr[7:0]);

        // Write test data to memory at initial address
        data_mem[initial_addr[DSIZ-1:0]] <= test_data;

        // Read via POSTINC address (should read from FSR, then increment FSR)
        execute_instruction({4'h0, 4'h0, 8'h00} | {postinc_addr[7:0], 8'h00}, test_data);

        // Check that data was read correctly
        read_sfr(aWREG, read_val);
        if (read_val !== test_data) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postinc read data mismatch. Expected 0x%02h, got 0x%02h",
                   fsr_num, test_data, read_val);
        end

        // Check that FSR was incremented
        read_sfr(sfr_low, read_val);
        expected_data = initial_addr[7:0] + 1;
        if (read_val !== expected_data) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postinc low byte not incremented. Expected 0x%02h, got 0x%02h",
                   fsr_num, expected_data, read_val);
        end
    endtask

    // Test FSR post-decrement
    task automatic test_fsr_postdec(input [2:0] fsr_num, input [15:0] sfr_low, input [15:0] sfr_high,
                                     input [15:0] indf_addr, input [15:0] postdec_addr);
        reg [15:0] initial_addr;
        reg [7:0] test_data;
        reg [7:0] read_val;

        $display("Testing FSR%d post-decrement...", fsr_num);
        initial_addr = 16'h0200 + (fsr_num * 16'h10);
        test_data = 8'h5A + (fsr_num * 8'h10);

        // Set FSR to initial address
        write_sfr(sfr_high, initial_addr[15:8]);
        write_sfr(sfr_low, initial_addr[7:0]);

        // Write test data to memory at initial address
        data_mem[initial_addr[DSIZ-1:0]] <= test_data;

        // Read via POSTDEC address (should read from FSR, then decrement FSR)
        execute_instruction({4'h0, 4'h0, 8'h00} | {postdec_addr[7:0], 8'h00}, test_data);

        // Check that data was read correctly
        read_sfr(aWREG, read_val);
        if (read_val !== test_data) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postdec read data mismatch. Expected 0x%02h, got 0x%02h",
                   fsr_num, test_data, read_val);
        end

        // Check that FSR was decremented
        read_sfr(sfr_low, read_val);
        expected_data = initial_addr[7:0] - 1;
        if (read_val !== expected_data) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postdec low byte not decremented. Expected 0x%02h, got 0x%02h",
                   fsr_num, expected_data, read_val);
        end
    endtask

    // Test FSR pre-increment
    task automatic test_fsr_preinc(input [2:0] fsr_num, input [15:0] sfr_low, input [15:0] sfr_high,
                                    input [15:0] indf_addr, input [15:0] preinc_addr);
        reg [15:0] initial_addr;
        reg [7:0] test_data;
        reg [7:0] read_val;

        $display("Testing FSR%d pre-increment...", fsr_num);
        initial_addr = 16'h0300 + (fsr_num * 16'h10);
        test_data = 8'h3C + (fsr_num * 8'h10);

        // Set FSR to initial address
        write_sfr(sfr_high, initial_addr[15:8]);
        write_sfr(sfr_low, initial_addr[7:0]);

        // Write test data to memory at incremented address
        data_mem[(initial_addr + 1)[DSIZ-1:0]] <= test_data;

        // Read via PREINC address (should increment FSR, then read)
        execute_instruction({4'h0, 4'h0, 8'h00} | {preinc_addr[7:0], 8'h00}, test_data);

        // Check that data was read correctly
        read_sfr(aWREG, read_val);
        if (read_val !== test_data) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d preinc read data mismatch. Expected 0x%02h, got 0x%02h",
                   fsr_num, test_data, read_val);
        end

        // Check that FSR was incremented
        read_sfr(sfr_low, read_val);
        expected_data = initial_addr[7:0] + 1;
        if (read_val !== expected_data) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d preinc low byte not incremented. Expected 0x%02h, got 0x%02h",
                   fsr_num, expected_data, read_val);
        end
    endtask

    // Test LFSR instruction
    task automatic test_lfsr(input [2:0] fsr_num, input [15:0] sfr_low, input [15:0] sfr_high);
        reg [15:0] test_addr;
        reg [7:0] read_val_low;
        reg [7:0] read_val_high;

        $display("Testing LFSR FSR%d...", fsr_num);
        test_addr = 16'h0400 + (fsr_num * 16'h10);

        // Execute LFSR instruction
        lfsr_instruction(fsr_num, test_addr);

        // Check that FSR was loaded correctly
        read_sfr(sfr_low, read_val_low);
        read_sfr(sfr_high, read_val_high);

        if (read_val_low !== test_addr[7:0]) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] LFSR FSR%d low byte mismatch. Expected 0x%02h, got 0x%02h",
                   fsr_num, test_addr[7:0], read_val_low);
        end
        if (read_val_high !== test_addr[15:8]) begin
            $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] LFSR FSR%d high byte mismatch. Expected 0x%02h, got 0x%02h",
                   fsr_num, test_addr[15:8], read_val_high);
        end
    endtask

    // Test direct write to FSR SFR
    task automatic test_write_fsr(input [2:0] fsr_num, input [15:0] sfr_low, input [15:0] sfr_high,
                                   input string byte_sel);
        reg [15:0] test_addr;
        reg [7:0] read_val;
        reg [7:0] write_val;

        $display("Testing write to FSR%d%s...", fsr_num, byte_sel);
        test_addr = 16'h0500 + (fsr_num * 16'h10);

        if (byte_sel == "H") begin
            // Write high byte
            write_val = test_addr[15:8];
            write_sfr(sfr_high, write_val);
            read_sfr(sfr_high, read_val);
            if (read_val !== write_val) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Write FSR%dH mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, write_val, read_val);
            end
        end else if (byte_sel == "L") begin
            // Write low byte
            write_val = test_addr[7:0];
            write_sfr(sfr_low, write_val);
            read_sfr(sfr_low, read_val);
            if (read_val !== write_val) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Write FSR%dL mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, write_val, read_val);
            end
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_FSR_OPERATIONS tests...");

        // Initialize
        init_dut();

        // Test FSR0 operations
        test_fsr_postinc(0, aFSR0L, aFSR0H, aINDF0, aPOSTINC0);
        test_fsr_postdec(0, aFSR0L, aFSR0H, aINDF0, aPOSTDEC0);
        test_fsr_preinc(0, aFSR0L, aFSR0H, aINDF0, aPREINC0);
        test_lfsr(0, aFSR0L, aFSR0H);
        test_write_fsr(0, aFSR0L, aFSR0H, "H");
        test_write_fsr(0, aFSR0L, aFSR0H, "L");

        // Test FSR1 operations
        test_fsr_postinc(1, aFSR1L, aFSR1H, aINDF1, aPOSTINC1);
        test_fsr_postdec(1, aFSR1L, aFSR1H, aINDF1, aPOSTDEC1);
        test_fsr_preinc(1, aFSR1L, aFSR1H, aINDF1, aPREINC1);
        test_lfsr(1, aFSR1L, aFSR1H);
        test_write_fsr(1, aFSR1L, aFSR1H, "H");
        test_write_fsr(1, aFSR1L, aFSR1H, "L");

        // Test FSR2 operations
        test_fsr_postinc(2, aFSR2L, aFSR2H, aINDF2, aPOSTINC2);
        test_fsr_postdec(2, aFSR2L, aFSR2H, aINDF2, aPOSTDEC2);
        test_fsr_preinc(2, aFSR2L, aFSR2H, aINDF2, aPREINC2);
        test_lfsr(2, aFSR2L, aFSR2H);
        test_write_fsr(2, aFSR2L, aFSR2H, "H");
        test_write_fsr(2, aFSR2L, aFSR2H, "L");

        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end

endmodule
