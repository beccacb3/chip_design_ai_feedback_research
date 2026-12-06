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

    // FSM states
    localparam [3:0] FSM_RUN = 4'h0;

    // Memory model
    reg [7:0] data_mem [0:(1<<DSIZ)-1];
    reg [15:0] instr_mem [0:(1<<ISIZ)-1];

    // Test control
    integer i;
    reg [7:0] expected_data;
    reg [7:0] read_val;
    reg [15:0] tmp_addr;
    reg [7:0] tmp_data;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wait for DUT to reach RUN state
    task automatic wait_run_state;
        integer timeout;
        begin
            timeout = 0;
            while ((timeout < 200) && (dut.rFSM != FSM_RUN)) begin
                @(posedge clk_i);
                timeout = timeout + 1;
            end
            if (timeout >= 200) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Timeout waiting for RUN state");
            end
        end
    endtask

    // Execute a single instruction with proper Wishbone handshake
    task automatic execute_instr;
        input [15:0] instr;
        input [7:0] dwb_read_val;
        reg [7:0] local_dwb_read;
        integer timeout;
        reg iwb_done;
        reg dwb_done;
        begin
            local_dwb_read = dwb_read_val;
            iwb_done = 1'b0;
            dwb_done = 1'b0;

            // Place instruction at PC=0
            instr_mem[0] = instr;

            // Wait for IWB strobe and respond
            timeout = 0;
            while (!iwb_done && timeout < 100) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    iwb_dat_i <= instr;
                    iwb_ack_i <= 1'b1;
                    iwb_done = 1'b1;
                end
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Timeout waiting for IWB strobe");
            end
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;

            // Wait for potential DWB strobe and respond
            timeout = 0;
            while (!dwb_done && timeout < 100) begin
                @(posedge clk_i);
                if (dwb_stb_o && !dwb_ack_i) begin
                    if (dwb_we_o) begin
                        // Write operation: capture data and acknowledge
                        data_mem[dwb_adr_o] = dwb_dat_o;
                        dwb_ack_i <= 1'b1;
                        dwb_done = 1'b1;
                    end else begin
                        // Read operation: provide data and acknowledge
                        dwb_dat_i <= local_dwb_read;
                        dwb_ack_i <= 1'b1;
                        dwb_done = 1'b1;
                    end
                end
                // Also check if instruction completed without DWB access
                if (!dwb_stb_o && iwb_stb_o && !iwb_ack_i) begin
                    // Core is fetching next instruction, DWB access complete or not needed
                    dwb_done = 1'b1;
                end
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Timeout waiting for DWB completion");
            end
            @(posedge clk_i);
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;

            // Wait a few cycles for state to settle
            repeat(4) @(posedge clk_i);
        end
    endtask

    // Write literal to WREG: MOVLW k
    task automatic movlw;
        input [7:0] k;
        reg [15:0] instr;
        begin
            // MOVLW: 0000 1110 kkkk kkkk
            instr = {4'h0, 4'hE, k};
            execute_instr(instr, 8'h00);
            // Update expected WREG
            data_mem[aWREG[DSIZ-1:0]] = k;
        end
    endtask

    // Move WREG to file register: MOVWF f
    task automatic movwf;
        input [15:0] f_addr;
        reg [15:0] instr;
        begin
            // MOVWF: 0000 0001 1fff ffff
            instr = {4'h0, 4'h1, 1'b1, f_addr[6:0]};
            execute_instr(instr, 8'h00);
            // Update expected memory
            data_mem[f_addr[DSIZ-1:0]] = data_mem[aWREG[DSIZ-1:0]];
        end
    endtask

    // Move file register to WREG: MOVF f, W
    task automatic movf_w;
        input [15:0] f_addr;
        reg [15:0] instr;
        reg [7:0] mem_val;
        begin
            // MOVF f, W: 0001 0000 1fff ffff
            mem_val = data_mem[f_addr[DSIZ-1:0]];
            instr = {4'h1, 4'h0, 1'b1, f_addr[6:0]};
            execute_instr(instr, mem_val);
            // WREG gets the value
            data_mem[aWREG[DSIZ-1:0]] = mem_val;
        end
    endtask

    // Write to SFR via data memory (MOVLW + MOVWF)
    task automatic write_sfr;
        input [15:0] sfr_addr;
        input [7:0] data;
        begin
            movlw(data);
            movwf(sfr_addr);
        end
    endtask

    // Read from SFR via data memory (MOVF)
    task automatic read_sfr;
        input [15:0] sfr_addr;
        output [7:0] data;
        begin
            movf_w(sfr_addr);
            data = data_mem[aWREG[DSIZ-1:0]];
        end
    endtask

    // LFSR instruction: load FSR from literal
    task automatic lfsr_instruction;
        input [1:0] fsr_num;
        input [15:0] fsr_value;
        reg [15:0] instr_hi;
        reg [15:0] instr_lo;
        integer timeout;
        reg iwb_done;
        begin
            // LFSR: 1110 1110 00ff kkkk  (first word)
            //       kkkk kkkk kkkk kkkk  (second word)
            instr_hi = {4'hE, 4'hE, 2'b00, fsr_num[1:0], fsr_value[11:8]};
            instr_lo = {8'h00, fsr_value[7:0]};

            // First word
            instr_mem[0] = instr_hi;
            instr_mem[1] = instr_lo;

            // Handle first IWB access
            iwb_done = 1'b0;
            timeout = 0;
            while (!iwb_done && timeout < 100) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    iwb_dat_i <= instr_hi;
                    iwb_ack_i <= 1'b1;
                    iwb_done = 1'b1;
                end
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Timeout waiting for LFSR first IWB strobe");
            end
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;

            // Handle second IWB access
            iwb_done = 1'b0;
            timeout = 0;
            while (!iwb_done && timeout < 100) begin
                @(posedge clk_i);
                if (iwb_stb_o && !iwb_ack_i) begin
                    iwb_dat_i <= instr_lo;
                    iwb_ack_i <= 1'b1;
                    iwb_done = 1'b1;
                end
                timeout = timeout + 1;
            end
            if (timeout >= 100) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Timeout waiting for LFSR second IWB strobe");
            end
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;

            // Wait for state to settle
            repeat(4) @(posedge clk_i);
        end
    endtask

    // Initialize DUT
    task automatic init_dut;
        begin
            clk_i = 0;
            rst_i = 1;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;

            // Initialize memories
            for (i = 0; i < (1<<DSIZ); i = i + 1) data_mem[i] = 8'h00;
            for (i = 0; i < (1<<ISIZ); i = i + 1) instr_mem[i] = 16'h0000;

            // Reset sequence
            repeat(10) @(posedge clk_i);
            rst_i = 0;
            repeat(5) @(posedge clk_i);

            // Wait for RUN state
            wait_run_state();
        end
    endtask

    // Test FSR post-increment
    task automatic test_fsr_postinc;
        input [1:0] fsr_num;
        input [15:0] sfr_low;
        input [15:0] sfr_high;
        input [15:0] postinc_addr;
        reg [15:0] initial_addr;
        reg [7:0] test_data;
        reg [7:0] read_val_low;
        reg [7:0] read_val_high;
        reg [15:0] expected_addr;
        begin
            $display("Testing FSR%d post-increment...", fsr_num);
            initial_addr = 16'h0100 + (fsr_num * 16'h10);
            test_data = 8'hA5 + (fsr_num * 8'h10);

            // Set FSR to initial address
            write_sfr(sfr_high, initial_addr[15:8]);
            write_sfr(sfr_low, initial_addr[7:0]);

            // Write test data to memory at initial address
            data_mem[initial_addr[DSIZ-1:0]] = test_data;

            // Read via POSTINC address (should read from FSR, then increment FSR)
            movf_w(postinc_addr);

            // Check that data was read correctly
            read_val_low = data_mem[aWREG[DSIZ-1:0]];
            if (read_val_low !== test_data) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postinc read data mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, test_data, read_val_low);
            end

            // Check that FSR was incremented
            read_sfr(sfr_low, read_val_low);
            read_sfr(sfr_high, read_val_high);
            expected_addr = initial_addr + 16'h1;
            if (read_val_low !== expected_addr[7:0]) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postinc low byte not incremented. Expected 0x%02h, got 0x%02h",
                       fsr_num, expected_addr[7:0], read_val_low);
            end
            if (read_val_high !== expected_addr[15:8]) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postinc high byte mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, expected_addr[15:8], read_val_high);
            end
        end
    endtask

    // Test FSR post-decrement
    task automatic test_fsr_postdec;
        input [1:0] fsr_num;
        input [15:0] sfr_low;
        input [15:0] sfr_high;
        input [15:0] postdec_addr;
        reg [15:0] initial_addr;
        reg [7:0] test_data;
        reg [7:0] read_val_low;
        reg [7:0] read_val_high;
        reg [15:0] expected_addr;
        begin
            $display("Testing FSR%d post-decrement...", fsr_num);
            initial_addr = 16'h0200 + (fsr_num * 16'h10);
            test_data = 8'h5A + (fsr_num * 8'h10);

            // Set FSR to initial address
            write_sfr(sfr_high, initial_addr[15:8]);
            write_sfr(sfr_low, initial_addr[7:0]);

            // Write test data to memory at initial address
            data_mem[initial_addr[DSIZ-1:0]] = test_data;

            // Read via POSTDEC address
            movf_w(postdec_addr);

            // Check that data was read correctly
            read_val_low = data_mem[aWREG[DSIZ-1:0]];
            if (read_val_low !== test_data) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postdec read data mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, test_data, read_val_low);
            end

            // Check that FSR was decremented
            read_sfr(sfr_low, read_val_low);
            read_sfr(sfr_high, read_val_high);
            expected_addr = initial_addr - 16'h1;
            if (read_val_low !== expected_addr[7:0]) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postdec low byte not decremented. Expected 0x%02h, got 0x%02h",
                       fsr_num, expected_addr[7:0], read_val_low);
            end
            if (read_val_high !== expected_addr[15:8]) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d postdec high byte mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, expected_addr[15:8], read_val_high);
            end
        end
    endtask

    // Test FSR pre-increment
    task automatic test_fsr_preinc;
        input [1:0] fsr_num;
        input [15:0] sfr_low;
        input [15:0] sfr_high;
        input [15:0] preinc_addr;
        reg [15:0] initial_addr;
        reg [7:0] test_data;
        reg [7:0] read_val_low;
        reg [7:0] read_val_high;
        reg [15:0] expected_addr;
        begin
            $display("Testing FSR%d pre-increment...", fsr_num);
            initial_addr = 16'h0300 + (fsr_num * 16'h10);
            test_data = 8'h3C + (fsr_num * 8'h10);

            // Set FSR to initial address
            write_sfr(sfr_high, initial_addr[15:8]);
            write_sfr(sfr_low, initial_addr[7:0]);

            // Write test data to memory at incremented address
            expected_addr = initial_addr + 16'h1;
            data_mem[expected_addr[DSIZ-1:0]] = test_data;

            // Read via PREINC address (should increment FSR, then read)
            movf_w(preinc_addr);

            // Check that data was read correctly
            read_val_low = data_mem[aWREG[DSIZ-1:0]];
            if (read_val_low !== test_data) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d preinc read data mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, test_data, read_val_low);
            end

            // Check that FSR was incremented
            read_sfr(sfr_low, read_val_low);
            read_sfr(sfr_high, read_val_high);
            if (read_val_low !== expected_addr[7:0]) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d preinc low byte not incremented. Expected 0x%02h, got 0x%02h",
                       fsr_num, expected_addr[7:0], read_val_low);
            end
            if (read_val_high !== expected_addr[15:8]) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] FSR%d preinc high byte mismatch. Expected 0x%02h, got 0x%02h",
                       fsr_num, expected_addr[15:8], read_val_high);
            end
        end
    endtask

    // Test LFSR instruction
    task automatic test_lfsr;
        input [1:0] fsr_num;
        input [15:0] sfr_low;
        input [15:0] sfr_high;
        reg [15:0] test_addr;
        reg [7:0] read_val_low;
        reg [7:0] read_val_high;
        begin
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
        end
    endtask

    // Test direct write to FSR SFR
    task automatic test_write_fsr;
        input [1:0] fsr_num;
        input [15:0] sfr_low;
        input [15:0] sfr_high;
        input string byte_sel;
        reg [15:0] test_addr;
        reg [7:0] read_val;
        reg [7:0] write_val;
        begin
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
        end
    endtask

    // Main test sequence
    initial begin
        $display("Starting REQ_FSR_OPERATIONS tests...");

        // Initialize
        init_dut();

        // Test FSR0 operations
        test_fsr_postinc(2'd0, aFSR0L, aFSR0H, aPOSTINC0);
        test_fsr_postdec(2'd0, aFSR0L, aFSR0H, aPOSTDEC0);
        test_fsr_preinc(2'd0, aFSR0L, aFSR0H, aPREINC0);
        test_lfsr(2'd0, aFSR0L, aFSR0H);
        test_write_fsr(2'd0, aFSR0L, aFSR0H, "H");
        test_write_fsr(2'd0, aFSR0L, aFSR0H, "L");

        // Test FSR1 operations
        test_fsr_postinc(2'd1, aFSR1L, aFSR1H, aPOSTINC1);
        test_fsr_postdec(2'd1, aFSR1L, aFSR1H, aPOSTDEC1);
        test_fsr_preinc(2'd1, aFSR1L, aFSR1H, aPREINC1);
        test_lfsr(2'd1, aFSR1L, aFSR1H);
        test_write_fsr(2'd1, aFSR1L, aFSR1H, "H");
        test_write_fsr(2'd1, aFSR1L, aFSR1H, "L");

        // Test FSR2 operations
        test_fsr_postinc(2'd2, aFSR2L, aFSR2H, aPOSTINC2);
        test_fsr_postdec(2'd2, aFSR2L, aFSR2H, aPOSTDEC2);
        test_fsr_preinc(2'd2, aFSR2L, aFSR2H, aPREINC2);
        test_lfsr(2'd2, aFSR2L, aFSR2H);
        test_write_fsr(2'd2, aFSR2L, aFSR2H, "H");
        test_write_fsr(2'd2, aFSR2L, aFSR2H, "L");

        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end

endmodule
