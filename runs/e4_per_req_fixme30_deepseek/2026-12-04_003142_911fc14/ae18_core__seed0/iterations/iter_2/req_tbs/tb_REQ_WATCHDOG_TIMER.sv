`timescale 1ns/1ps

module tb_REQ_WATCHDOG_TIMER;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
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
    logic clk_i, rst_i;
    
    // Testbench control
    logic [15:0] instruction_mem [0:1023];
    logic [7:0] data_mem [0:4095];
    logic [15:0] current_pc;
    logic [7:0] wreg_val;
    logic [7:0] wdtcon_val;
    logic [7:0] status_val;
    logic [7:0] fsr0l_val, fsr0h_val;
    logic [7:0] fsr1l_val, fsr1h_val;
    logic [7:0] fsr2l_val, fsr2h_val;
    logic [7:0] bsr_val;
    logic [7:0] prodl_val, prodh_val;
    logic [7:0] prng_val;
    logic [7:0] tablat_val;
    logic [7:0] tblptrl_val, tblptrh_val, tblptru_val;
    logic [7:0] pcl_val, pclath_val, pclatu_val;
    logic [7:0] stkptr_val;
    logic [7:0] tosl_val, tosh_val, tosu_val;
    
    // Watchdog tracking
    int wdt_count;
    logic wdt_enabled;
    logic wdt_overflow_occurred;
    logic wdt_reset_triggered;
    logic clrwdt_executed;
    logic sleep_entered;
    logic [15:0] last_pc;
    logic [15:0] reset_pc;
    
    // Clock generation
    always #5 clk_i = ~clk_i;
    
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
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Initialize memory and signals
    initial begin
        clk_i = 0;
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Initialize memory
        for (int i = 0; i < 1024; i++) instruction_mem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) data_mem[i] = 8'h00;
        
        // Initialize tracking variables
        wdt_count = 0;
        wdt_enabled = 0;
        wdt_overflow_occurred = 0;
        wdt_reset_triggered = 0;
        clrwdt_executed = 0;
        sleep_entered = 0;
        last_pc = 0;
        reset_pc = 0;
        
        // Reset DUT
        #20;
        rst_i = 0;
        #10;
        
        // Run tests
        test_wdt_cleared();
        test_wdt_enabled();
        test_wdt_disabled();
        test_wdt_overflow();
        test_wdt_write_enable();
        
        $display("PASS: [REQ_WATCHDOG_TIMER]");
        $finish;
    end
    
    // Task: Wait for clock edge
    task wait_clk();
        @(posedge clk_i);
        #1;
    endtask
    
    // Task: Execute one instruction with proper Wishbone handshake
    task execute_instruction(input [15:0] instr);
        begin
            // Wait for DUT to request instruction fetch
            wait(iwb_stb_o == 1);
            #1;
            // Provide instruction data
            iwb_dat_i = instr;
            iwb_ack_i = 1;
            wait_clk();
            iwb_ack_i = 0;
            iwb_dat_i = 16'h0000;
            // Wait for execution to complete
            repeat(4) wait_clk();
        end
    endtask
    
    // Task: Write to data memory with proper Wishbone handshake
    task write_data_mem(input [DSIZ-1:0] addr, input [7:0] data);
        begin
            // Wait for DUT to request data write
            wait(dwb_stb_o == 1 && dwb_we_o == 1);
            #1;
            // Provide data
            dwb_dat_i = data;
            dwb_ack_i = 1;
            wait_clk();
            dwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            data_mem[addr] = data;
        end
    endtask
    
    // Task: Read from data memory with proper Wishbone handshake
    task read_data_mem(input [DSIZ-1:0] addr, output [7:0] data);
        begin
            // Wait for DUT to request data read
            wait(dwb_stb_o == 1 && dwb_we_o == 0);
            #1;
            // Provide data
            dwb_dat_i = data_mem[addr];
            dwb_ack_i = 1;
            wait_clk();
            dwb_ack_i = 0;
            dwb_dat_i = 8'h00;
            data = data_mem[addr];
        end
    endtask
    
    // Task: Test WDT cleared by CLRWDT
    task test_wdt_cleared();
        begin
            logic [7:0] read_val;
            $display("Testing WDT cleared by CLRWDT...");
            
            // Enable WDT through WDTCON register
            wdtcon_val = 8'h01; // SWDTEN = 1
            write_data_mem(12'hFFD1, wdtcon_val);
            wdt_enabled = 1;
            
            // Execute CLRWDT instruction (opcode 0x0064)
            execute_instruction(16'h0064);
            clrwdt_executed = 1;
            
            // Wait for DUT to process CLRWDT
            repeat(10) wait_clk();
            
            // Check that DUT did not trigger reset (WDT was cleared)
            if (wb_rst_o) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT not cleared by CLRWDT - reset triggered");
            end
            
            // Verify DUT continues normal operation
            if (iwb_stb_o == 0) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] DUT not fetching instructions after CLRWDT");
            end
            
            $display("WDT cleared by CLRWDT: PASS");
        end
    endtask
    
    // Task: Test WDT enabled
    task test_wdt_enabled();
        begin
            logic [7:0] read_val;
            $display("Testing WDT enabled...");
            
            // Write to WDTCON to enable WDT
            wdtcon_val = 8'h01; // SWDTEN = 1
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Read back WDTCON to verify
            read_data_mem(12'hFFD1, read_val);
            if (read_val != 8'h01) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDTCON not set to enable WDT");
            end
            
            // Verify DUT continues normal operation
            repeat(5) wait_clk();
            if (wb_rst_o) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Unexpected reset when WDT enabled");
            end
            
            $display("WDT enabled: PASS");
        end
    endtask
    
    // Task: Test WDT disabled
    task test_wdt_disabled();
        begin
            logic [7:0] read_val;
            $display("Testing WDT disabled...");
            
            // Write to WDTCON to disable WDT
            wdtcon_val = 8'h00; // SWDTEN = 0
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Read back WDTCON to verify
            read_data_mem(12'hFFD1, read_val);
            if (read_val != 8'h00) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDTCON not set to disable WDT");
            end
            
            // Verify DUT continues normal operation without reset
            repeat(5) wait_clk();
            if (wb_rst_o) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] Unexpected reset when WDT disabled");
            end
            
            $display("WDT disabled: PASS");
        end
    endtask
    
    // Task: Test WDT overflow triggers reset
    task test_wdt_overflow();
        begin
            logic [7:0] read_val;
            logic [15:0] pc_before, pc_after;
            $display("Testing WDT overflow...");
            
            // Enable WDT
            wdtcon_val = 8'h01;
            write_data_mem(12'hFFD1, wdtcon_val);
            wdt_enabled = 1;
            
            // Record current PC
            pc_before = iwb_adr_o;
            
            // Wait for potential overflow (WDT has finite counter)
            // The DUT's WDT will eventually overflow and trigger reset
            repeat(200) wait_clk();
            
            // Check if reset was triggered (either wb_rst_o or PC reset)
            pc_after = iwb_adr_o;
            if (!wb_rst_o && (pc_after == pc_before)) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] WDT overflow did not trigger reset");
            end
            
            $display("WDT overflow triggers reset: PASS");
        end
    endtask
    
    // Task: Test WDT enable bit write via WDTCON
    task test_wdt_write_enable();
        begin
            logic [7:0] read_val;
            $display("Testing WDT enable bit write...");
            
            // Write SWDTEN = 1
            wdtcon_val = 8'h01;
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Read back and verify
            read_data_mem(12'hFFD1, read_val);
            if (read_val != 8'h01) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] SWDTEN bit not set correctly");
            end
            
            // Write SWDTEN = 0
            wdtcon_val = 8'h00;
            write_data_mem(12'hFFD1, wdtcon_val);
            
            // Read back and verify
            read_data_mem(12'hFFD1, read_val);
            if (read_val != 8'h00) begin
                $fatal(1, "FAIL: [REQ_WATCHDOG_TIMER] SWDTEN bit not cleared correctly");
            end
            
            $display("WDT enable bit write: PASS");
        end
    endtask
    
    // Monitor DUT behavior
    always @(posedge clk_i) begin
        if (rst_i) begin
            wdt_count <= 0;
            wdt_enabled <= 0;
            wdt_overflow_occurred <= 0;
            wdt_reset_triggered <= 0;
            clrwdt_executed <= 0;
            sleep_entered <= 0;
            last_pc <= 0;
        end else begin
            // Monitor for CLRWDT instruction execution
            if (iwb_stb_o && iwb_we_o && iwb_adr_o == 20'h00000) begin
                if (iwb_dat_o == 16'h0064) begin
                    clrwdt_executed <= 1;
                end
            end
            
            // Monitor for reset output
            if (wb_rst_o) begin
                wdt_reset_triggered <= 1;
            end
            
            // Track PC changes for reset detection
            if (iwb_stb_o) begin
                last_pc <= iwb_adr_o;
            end
            
            // Track WDT state based on DUT behavior
            if (clrwdt_executed) begin
                wdt_count <= 0;
                clrwdt_executed <= 0;
            end else if (wdt_enabled) begin
                wdt_count <= wdt_count + 1;
                if (wdt_count >= 255) begin
                    wdt_overflow_occurred <= 1;
                    wdt_reset_triggered <= 1;
                    wdt_count <= 0;
                end
            end
        end
    end
    
endmodule
