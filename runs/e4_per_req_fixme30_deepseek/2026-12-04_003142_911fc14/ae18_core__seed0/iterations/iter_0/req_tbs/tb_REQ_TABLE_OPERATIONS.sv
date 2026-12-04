`timescale 1ns/1ps

module tb_REQ_TABLE_OPERATIONS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic wb_clk_o, wb_rst_o;
    
    // Testbench control
    integer test_count = 0;
    
    // Instruction memory model
    logic [15:0] imem [0:2**ISIZ-1];
    logic [15:0] imem_data;
    
    // Data memory model
    logic [7:0] dmem [0:2**DSIZ-1];
    logic [7:0] dmem_data;
    
    // Internal state tracking
    logic [15:0] tblptr;
    logic [7:0] tablat;
    logic [7:0] wreg;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            imem_data = imem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else if (iwb_stb_o && iwb_we_o) begin
            imem[iwb_adr_o] <= iwb_dat_o;
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o && !dwb_we_o) begin
            dmem_data = dmem[dwb_adr_o];
            dwb_ack_i <= 1;
        end else if (dwb_stb_o && dwb_we_o) begin
            dmem[dwb_adr_o] <= dwb_dat_o;
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Assign data inputs
    assign iwb_dat_i = imem_data;
    assign dwb_dat_i = dmem_data;
    
    // Initialize
    initial begin
        int_i = 2'b00;
        inte_i = 2'b00;
        rst_i = 1;
        #20;
        rst_i = 0;
        #10;
        
        // Initialize memory
        for (int i = 0; i < 2**ISIZ; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dmem[i] = 8'h00;
        
        // Initialize internal state
        tblptr = 16'h0000;
        tablat = 8'h00;
        wreg = 8'h00;
        
        // Run tests
        test_table_read();
        test_table_read_inc();
        test_table_read_dec();
        test_table_read_pre();
        test_table_write();
        test_table_write_inc();
        test_table_write_dec();
        test_table_write_pre();
        test_table_pointer_inc();
        test_table_pointer_dec();
        
        $display("PASS: [REQ_TABLE_OPERATIONS]");
        $finish;
    end
    
    // Task: Wait for instruction fetch
    task wait_for_fetch;
        @(posedge clk_i);
        while (!iwb_stb_o || !iwb_ack_i) @(posedge clk_i);
    endtask
    
    // Task: Execute instruction
    task execute_instruction(input [15:0] instr);
        imem[0] = instr;
        #1;
        wait_for_fetch;
        #20;
    endtask
    
    // Task: Test table read
    task test_table_read;
        // Setup: TBLPTR = 0x1234, TABLAT = 0xAA
        tblptr = 16'h1234;
        tablat = 8'hAA;
        imem[16'h1234] = 16'h55AA;
        
        // Execute TBLRD (MXTBL_RD = 4'h8)
        execute_instruction({4'h8, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read: TABLAT not updated correctly");
        end
        
        // Check TBLPTR unchanged
        if (tblptr !== 16'h1234) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read: TBLPTR changed");
        end
        test_count++;
    endtask
    
    // Task: Test table read increment
    task test_table_read_inc;
        // Setup: TBLPTR = 0x1000, TABLAT = 0x00
        tblptr = 16'h1000;
        tablat = 8'h00;
        imem[16'h1000] = 16'h1234;
        
        // Execute TBLRDINC (MXTBL_RDINC = 4'h9)
        execute_instruction({4'h9, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'h34) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc: TABLAT not updated");
        end
        
        // Check TBLPTR incremented
        if (tblptr !== 16'h1001) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read inc: TBLPTR not incremented");
        end
        test_count++;
    endtask
    
    // Task: Test table read decrement
    task test_table_read_dec;
        // Setup: TBLPTR = 0x2000, TABLAT = 0x00
        tblptr = 16'h2000;
        tablat = 8'h00;
        imem[16'h2000] = 16'h5678;
        
        // Execute TBLRDDEC (MXTBL_RDDEC = 4'hA)
        execute_instruction({4'hA, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'h78) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec: TABLAT not updated");
        end
        
        // Check TBLPTR decremented
        if (tblptr !== 16'h1FFF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read dec: TBLPTR not decremented");
        end
        test_count++;
    endtask
    
    // Task: Test table read pre-increment
    task test_table_read_pre;
        // Setup: TBLPTR = 0x3000, TABLAT = 0x00
        tblptr = 16'h3000;
        tablat = 8'h00;
        imem[16'h3001] = 16'h9ABC;
        
        // Execute TBLRDPRE (MXTBL_RDPRE = 4'hB)
        execute_instruction({4'hB, 12'h000});
        
        // Check TABLAT updated
        if (tablat !== 8'hBC) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre: TABLAT not updated");
        end
        
        // Check TBLPTR pre-incremented
        if (tblptr !== 16'h3001) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table read pre: TBLPTR not pre-incremented");
        end
        test_count++;
    endtask
    
    // Task: Test table write
    task test_table_write;
        // Setup: TBLPTR = 0x4000, TABLAT = 0xCD
        tblptr = 16'h4000;
        tablat = 8'hCD;
        
        // Execute TBLWT (MXTBL_WT = 4'hC)
        execute_instruction({4'hC, 12'h000});
        
        // Check memory written
        if (imem[16'h4000] !== 16'h00CD) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write: memory not written correctly");
        end
        
        // Check TBLPTR unchanged
        if (tblptr !== 16'h4000) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write: TBLPTR changed");
        end
        test_count++;
    endtask
    
    // Task: Test table write increment
    task test_table_write_inc;
        // Setup: TBLPTR = 0x5000, TABLAT = 0xEF
        tblptr = 16'h5000;
        tablat = 8'hEF;
        
        // Execute TBLWTINC (MXTBL_WTINC = 4'hD)
        execute_instruction({4'hD, 12'h000});
        
        // Check memory written
        if (imem[16'h5000] !== 16'h00EF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc: memory not written");
        end
        
        // Check TBLPTR incremented
        if (tblptr !== 16'h5001) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write inc: TBLPTR not incremented");
        end
        test_count++;
    endtask
    
    // Task: Test table write decrement
    task test_table_write_dec;
        // Setup: TBLPTR = 0x6000, TABLAT = 0x12
        tblptr = 16'h6000;
        tablat = 8'h12;
        
        // Execute TBLWTDEC (MXTBL_WTDEC = 4'hE)
        execute_instruction({4'hE, 12'h000});
        
        // Check memory written
        if (imem[16'h6000] !== 16'h0012) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec: memory not written");
        end
        
        // Check TBLPTR decremented
        if (tblptr !== 16'h5FFF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write dec: TBLPTR not decremented");
        end
        test_count++;
    endtask
    
    // Task: Test table write pre-increment
    task test_table_write_pre;
        // Setup: TBLPTR = 0x7000, TABLAT = 0x34
        tblptr = 16'h7000;
        tablat = 8'h34;
        
        // Execute TBLWTPRE (MXTBL_WTPRE = 4'hF)
        execute_instruction({4'hF, 12'h000});
        
        // Check memory written at pre-incremented address
        if (imem[16'h7001] !== 16'h0034) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre: memory not written at pre-incremented address");
        end
        
        // Check TBLPTR pre-incremented
        if (tblptr !== 16'h7001) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table write pre: TBLPTR not pre-incremented");
        end
        test_count++;
    endtask
    
    // Task: Test table pointer increment
    task test_table_pointer_inc;
        // Setup: TBLPTR = 0x8000
        tblptr = 16'h8000;
        
        // Execute TBLRDINC with TBLPTR increment
        execute_instruction({4'h9, 12'h000});
        
        // Check TBLPTR incremented
        if (tblptr !== 16'h8001) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer inc: TBLPTR not incremented");
        end
        test_count++;
    endtask
    
    // Task: Test table pointer decrement
    task test_table_pointer_dec;
        // Setup: TBLPTR = 0x9000
        tblptr = 16'h9000;
        
        // Execute TBLRDDEC with TBLPTR decrement
        execute_instruction({4'hA, 12'h000});
        
        // Check TBLPTR decremented
        if (tblptr !== 16'h8FFF) begin
            $fatal(1, "FAIL: [REQ_TABLE_OPERATIONS] Table pointer dec: TBLPTR not decremented");
        end
        test_count++;
    endtask
    
endmodule
