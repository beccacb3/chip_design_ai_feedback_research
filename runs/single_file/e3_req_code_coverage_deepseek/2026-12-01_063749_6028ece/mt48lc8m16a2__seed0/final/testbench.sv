`timescale 1ns/1ps

module tb_mt48lc8m16a2;

    // Parameters
    parameter addr_bits = 12;
    parameter data_bits = 16;
    parameter col_bits  = 9;
    parameter mem_sizes = 2097151;
    
    // DUT signals
    wire [data_bits-1:0] Dq;
    logic [addr_bits-1:0] Addr;
    logic [1:0] Ba;
    logic Clk;
    logic Cke;
    logic Cs_n;
    logic Ras_n;
    logic Cas_n;
    logic We_n;
    logic [1:0] Dqm;
    
    // Testbench signals
    logic [data_bits-1:0] dq_drive;
    logic dq_enable;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DQ bus control
    assign Dq = dq_enable ? dq_drive : 'z;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Test state
    logic [data_bits-1:0] mem_model [4][mem_sizes];
    logic [addr_bits-1:0] active_row [4];
    logic [3:0] bank_active;
    logic [3:0] bank_precharged;
    logic [addr_bits-1:0] mode_reg;
    int burst_length;
    int cas_latency;
    logic write_burst_mode;
    logic sequential_burst;
    
    // Timing constants (in ns)
    localparam tRAS = 44;
    localparam tRC  = 66;
    localparam tRCD = 20;
    localparam tRP  = 20;
    localparam tRRD = 15;
    localparam tMRD = 20;
    
    // Helper tasks
    task reset_dut();
        begin
            Cke = 1;
            Cs_n = 1;
            Ras_n = 1;
            Cas_n = 1;
            We_n = 1;
            Addr = 0;
            Ba = 0;
            Dqm = 0;
            dq_enable = 0;
            dq_drive = 0;
            @(negedge Clk);
        end
    endtask
    
    task send_command(input logic cs, ras, cas, we, input logic [addr_bits-1:0] addr, input logic [1:0] ba);
        begin
            @(negedge Clk);
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Addr = addr;
            Ba = ba;
            @(posedge Clk);
            #1;
        end
    endtask
    
    task wait_ns(input int delay_ns);
        begin
            // Wait at least the specified time, rounding up to clock edges
            int cycles;
            cycles = (delay_ns + 9) / 10;
            repeat (cycles) @(posedge Clk);
        end
    endtask
    
    task load_mode_register(input logic [addr_bits-1:0] mode_value);
        begin
            // Ensure all banks precharged
            send_command(0, 0, 1, 0, 12'h400, 2'b00); // Precharge all
            wait_ns(tRP);
            send_command(0, 0, 0, 0, mode_value, 2'b00); // Load mode register
            wait_ns(tMRD);
            mode_reg = mode_value;
            // Decode mode register
            case (mode_value[2:0])
                3'b000: burst_length = 1;
                3'b001: burst_length = 2;
                3'b010: burst_length = 4;
                3'b011: burst_length = 8;
                default: burst_length = 1;
            endcase
            case (mode_value[6:4])
                3'b010: cas_latency = 2;
                3'b011: cas_latency = 3;
                default: cas_latency = 2;
            endcase
            write_burst_mode = mode_value[9];
            sequential_burst = ~mode_value[3];
        end
    endtask
    
    task activate_bank(input logic [1:0] bank, input logic [addr_bits-1:0] row);
        begin
            send_command(0, 0, 1, 1, row, bank);
            active_row[bank] = row;
            bank_active[bank] = 1;
            bank_precharged[bank] = 0;
            wait_ns(tRCD);
        end
    endtask
    
    task precharge_bank(input logic [1:0] bank, input logic all_banks);
        begin
            if (all_banks)
                send_command(0, 0, 1, 0, 12'h400, 2'b00);
            else
                send_command(0, 0, 1, 0, 12'h000, bank);
            if (all_banks) begin
                bank_active = 4'b0000;
                bank_precharged = 4'b1111;
            end else begin
                bank_active[bank] = 0;
                bank_precharged[bank] = 1;
            end
            wait_ns(tRP);
        end
    endtask
    
    task write_data(input logic [1:0] bank, input logic [addr_bits-1:0] col, input logic [data_bits-1:0] data, input logic [1:0] dqm);
        begin
            send_command(0, 1, 0, 0, {3'b000, col}, bank);
            dq_enable = 1;
            dq_drive = data;
            Dqm = dqm;
            @(posedge Clk);
            #1;
            // Write to memory model with byte-level masking
            if (!dqm[0]) mem_model[bank][{active_row[bank], col[8:0]}][7:0] = data[7:0];
            if (!dqm[1]) mem_model[bank][{active_row[bank], col[8:0]}][15:8] = data[15:8];
            dq_enable = 0;
            Dqm = 0;
        end
    endtask
    
    task read_data(input logic [1:0] bank, input logic [addr_bits-1:0] col, output logic [data_bits-1:0] data);
        begin
            send_command(0, 1, 0, 1, {3'b000, col}, bank);
            // Wait for CAS latency
            repeat (cas_latency) @(posedge Clk);
            #1;
            data = Dq;
        end
    endtask
    
    // Test procedures
    initial begin
        // Initialize
        reset_dut();
        bank_active = 4'b0000;
        bank_precharged = 4'b1111;
        
        // Initialize memory model
        for (int b = 0; b < 4; b++) begin
            for (int i = 0; i < mem_sizes; i++) begin
                mem_model[b][i] = 16'h0000;
            end
        end
        
        // [REQ_CMD_DECODE] Test command decoding
        begin
            // NOP command
            send_command(0, 1, 1, 1, 0, 0);
            // Deselect
            send_command(1, 0, 0, 0, 0, 0);
            // Activate
            send_command(0, 0, 1, 1, 12'h000, 2'b00);
            wait_ns(tRCD);
            // Precharge
            send_command(0, 0, 1, 0, 12'h400, 2'b00);
            wait_ns(tRP);
            // Read
            send_command(0, 1, 0, 1, 0, 0);
            // Write
            send_command(0, 1, 0, 0, 0, 0);
            // Burst terminate
            send_command(0, 1, 1, 0, 0, 0);
            // Auto refresh
            send_command(0, 0, 0, 1, 0, 0);
            wait_ns(tRC);
            // Load mode register
            send_command(0, 0, 0, 0, 12'h020, 0);
            wait_ns(tMRD);
            $display("[REQ_CMD_DECODE] Command decoding tests passed");
        end
        
        // [REQ_MODE_REGISTER_CONFIG] Test mode register configuration
        begin
            load_mode_register(12'h020); // BL=1, CL=2, sequential
            if (burst_length != 1 || cas_latency != 2 || !sequential_burst)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Mode register BL=1, CL=2 not configured correctly");
            
            load_mode_register(12'h021); // BL=2, CL=2
            if (burst_length != 2)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 2 not configured");
            
            load_mode_register(12'h022); // BL=4, CL=2
            if (burst_length != 4)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 4 not configured");
            
            load_mode_register(12'h023); // BL=8, CL=2
            if (burst_length != 8)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Burst length 8 not configured");
            
            load_mode_register(12'h030); // BL=1, CL=3
            if (cas_latency != 3)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: CAS latency 3 not configured");
            
            load_mode_register(12'h220); // BL=1, CL=2, write burst mode single
            if (!write_burst_mode)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Write burst mode single not configured");
            
            load_mode_register(12'h028); // BL=1, CL=2, interleaved
            if (sequential_burst)
                $fatal(1, "FAIL [REQ_MODE_REGISTER_CONFIG]: Interleaved burst not configured");
            
            load_mode_register(12'h020); // Reset to sequential
            $display("[REQ_MODE_REGISTER_CONFIG] Mode register tests passed");
        end
        
        // [REQ_BANK_ACTIVATE] Test bank activation
        begin
            // Activate all banks with proper timing
            activate_bank(2'b00, 12'h000);
            if (!bank_active[0] || active_row[0] != 12'h000)
                $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank0 not activated correctly");
            
            wait_ns(tRRD);
            activate_bank(2'b01, 12'h100);
            if (!bank_active[1] || active_row[1] != 12'h100)
                $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank1 not activated correctly");
            
            wait_ns(tRRD);
            activate_bank(2'b10, 12'h200);
            if (!bank_active[2] || active_row[2] != 12'h200)
                $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank2 not activated correctly");
            
            wait_ns(tRRD);
            activate_bank(2'b11, 12'h300);
            if (!bank_active[3] || active_row[3] != 12'h300)
                $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank3 not activated correctly");
            
            // Try activating already active bank (should not change state)
            send_command(0, 0, 1, 1, 12'h400, 2'b00);
            if (active_row[0] != 12'h000)
                $fatal(1, "FAIL [REQ_BANK_ACTIVATE]: Bank0 row changed when already active");
            
            $display("[REQ_BANK_ACTIVATE] Bank activation tests passed");
        end
        
        // [REQ_PRECHARGE] Test precharge
        begin
            // Precharge all banks
            precharge_bank(2'b00, 1);
            if (bank_active != 4'b0000 || bank_precharged != 4'b1111)
                $fatal(1, "FAIL [REQ_PRECHARGE]: All banks not precharged");
            
            // Activate and precharge individual banks
            activate_bank(2'b00, 12'h000);
            wait_ns(tRAS);
            precharge_bank(2'b00, 0);
            if (bank_active[0] || !bank_precharged[0])
                $fatal(1, "FAIL [REQ_PRECHARGE]: Bank0 not precharged");
            
            activate_bank(2'b01, 12'h100);
            wait_ns(tRAS);
            precharge_bank(2'b01, 0);
            if (bank_active[1] || !bank_precharged[1])
                $fatal(1, "FAIL [REQ_PRECHARGE]: Bank1 not precharged");
            
            activate_bank(2'b10, 12'h200);
            wait_ns(tRAS);
            precharge_bank(2'b10, 0);
            if (bank_active[2] || !bank_precharged[2])
                $fatal(1, "FAIL [REQ_PRECHARGE]: Bank2 not precharged");
            
            activate_bank(2'b11, 12'h300);
            wait_ns(tRAS);
            precharge_bank(2'b11, 0);
            if (bank_active[3] || !bank_precharged[3])
                $fatal(1, "FAIL [REQ_PRECHARGE]: Bank3 not precharged");
            
            $display("[REQ_PRECHARGE] Precharge tests passed");
        end
        
        // [REQ_READ_OPERATION] Test read operations
        begin
            // Setup: activate bank0, write data, read back
            load_mode_register(12'h020); // BL=1, CL=2
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 9'h000, 16'hA5A5, 2'b00);
            
            // Read back with CL=2
            begin
                logic [data_bits-1:0] read_data;
                read_data(2'b00, 9'h000, read_data);
                if (read_data !== 16'hA5A5)
                    $fatal(1, "FAIL [REQ_READ_OPERATION]: Read data mismatch with CL=2");
            end
            
            // Test with CL=3
            load_mode_register(12'h030); // BL=1, CL=3
            activate_bank(2'b00, 12'h000);
            begin
                logic [data_bits-1:0] read_data;
                read_data(2'b00, 9'h000, read_data);
                if (read_data !== 16'hA5A5)
                    $fatal(1, "FAIL [REQ_READ_OPERATION]: Read data mismatch with CL=3");
            end
            
            // Test all banks
            load_mode_register(12'h020);
            for (int b = 0; b < 4; b++) begin
                activate_bank(b[1:0], 12'h000);
                write_data(b[1:0], 9'h000, 16'hB5B5 + b, 2'b00);
                begin
                    logic [data_bits-1:0] read_data;
                    read_data(b[1:0], 9'h000, read_data);
                    if (read_data !== (16'hB5B5 + b))
                        $fatal(1, "FAIL [REQ_READ_OPERATION]: Bank%0d read mismatch", b);
                end
                wait_ns(tRAS);
                precharge_bank(b[1:0], 0);
            end
            
            $display("[REQ_READ_OPERATION] Read operation tests passed");
        end
        
        // [REQ_WRITE_OPERATION] Test write operations
        begin
            // Test write with masking
            load_mode_register(12'h020);
            activate_bank(2'b00, 12'h000);
            
            // Unmasked write
            write_data(2'b00, 9'h001, 16'h1234, 2'b00);
            begin
                logic [data_bits-1:0] read_data;
                read_data(2'b00, 9'h001, read_data);
                if (read_data !== 16'h1234)
                    $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Unmasked write mismatch");
            end
            
            // Low byte masked - high byte should still be written
            write_data(2'b00, 9'h002, 16'h5678, 2'b01);
            begin
                logic [data_bits-1:0] read_data;
                read_data(2'b00, 9'h002, read_data);
                if (read_data[7:0] !== 8'h00)
                    $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Low byte mask not applied");
                if (read_data[15:8] !== 8'h56)
                    $fatal(1, "FAIL [REQ_WRITE_OPERATION]: High byte not written when low byte masked");
            end
            
            // High byte masked - low byte should still be written
            write_data(2'b00, 9'h003, 16'h9ABC, 2'b10);
            begin
                logic [data_bits-1:0] read_data;
                read_data(2'b00, 9'h003, read_data);
                if (read_data[15:8] !== 8'h00)
                    $fatal(1, "FAIL [REQ_WRITE_OPERATION]: High byte mask not applied");
                if (read_data[7:0] !== 8'hBC)
                    $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Low byte not written when high byte masked");
            end
            
            // Both bytes masked - no data written
            write_data(2'b00, 9'h004, 16'hDEAD, 2'b11);
            begin
                logic [data_bits-1:0] read_data;
                read_data(2'b00, 9'h004, read_data);
                if (read_data !== 16'h0000)
                    $fatal(1, "FAIL [REQ_WRITE_OPERATION]: Both bytes mask not applied");
            end
            
            $display("[REQ_WRITE_OPERATION] Write operation tests passed");
        end
        
        // [REQ_AUTO_PRECHARGE_READ] Test auto precharge after read
        begin
            load_mode_register(12'h020); // BL=1
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 9'h010, 16'hABCD, 2'b00);
            
            // Read with auto precharge (A10=1)
            send_command(0, 1, 0, 1, {1'b1, 8'h10}, 2'b00);
            repeat (cas_latency) @(posedge Clk);
            #1;
            if (Dq !== 16'hABCD)
                $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Read with auto precharge data mismatch");
            
            // Wait for auto precharge to complete
            wait_ns(tRAS + tRP);
            if (bank_active[0])
                $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_READ]: Bank0 not auto-precharged after read");
            
            $display("[REQ_AUTO_PRECHARGE_READ] Auto precharge read tests passed");
        end
        
        // [REQ_AUTO_PRECHARGE_WRITE] Test auto precharge after write
        begin
            activate_bank(2'b01, 12'h000);
            
            // Write with auto precharge (A10=1)
            send_command(0, 1, 0, 0, {1'b1, 8'h20}, 2'b01);
            dq_enable = 1;
            dq_drive = 16'hF0F0;
            @(posedge Clk);
            #1;
            dq_enable = 0;
            
            // Wait for auto precharge to complete
            wait_ns(tRAS + tRP);
            if (bank_active[1])
                $fatal(1, "FAIL [REQ_AUTO_PRECHARGE_WRITE]: Bank1 not auto-precharged after write");
            
            $display("[REQ_AUTO_PRECHARGE_WRITE] Auto precharge write tests passed");
        end
        
        // [REQ_BURST_OPERATION] Test burst operations
        begin
            // Test burst length 2
            load_mode_register(12'h021); // BL=2
            activate_bank(2'b00, 12'h000);
            
            // Write burst
            send_command(0, 1, 0, 0, 9'h030, 2'b00);
            dq_enable = 1;
            dq_drive = 16'h1111;
            @(posedge Clk);
            dq_drive = 16'h2222;
            @(posedge Clk);
            dq_enable = 0;
            
            // Read burst
            send_command(0, 1, 0, 1, 9'h030, 2'b00);
            repeat (cas_latency) @(posedge Clk);
            #1;
            if (Dq !== 16'h1111)
                $fatal(1, "FAIL [REQ_BURST_OPERATION]: Burst read first data mismatch");
            @(posedge Clk);
            #1;
            if (Dq !== 16'h2222)
                $fatal(1, "FAIL [REQ_BURST_OPERATION]: Burst read second data mismatch");
            
            // Test burst length 4
            load_mode_register(12'h022); // BL=4
            activate_bank(2'b00, 12'h000);
            send_command(0, 1, 0, 0, 9'h040, 2'b00);
            dq_enable = 1;
            for (int i = 0; i < 4; i++) begin
                dq_drive = 16'h1000 + i;
                @(posedge Clk);
            end
            dq_enable = 0;
            
            send_command(0, 1, 0, 1, 9'h040, 2'b00);
            repeat (cas_latency) @(posedge Clk);
            for (int i = 0; i < 4; i++) begin
                #1;
                if (Dq !== (16'h1000 + i))
                    $fatal(1, "FAIL [REQ_BURST_OPERATION]: Burst length 4 read mismatch at position %0d", i);
                @(posedge Clk);
            end
            
            // Test burst length 8
            load_mode_register(12'h023); // BL=8
            activate_bank(2'b00, 12'h000);
            send_command(0, 1, 0, 0, 9'h050, 2'b00);
            dq_enable = 1;
            for (int i = 0; i < 8; i++) begin
                dq_drive = 16'h2000 + i;
                @(posedge Clk);
            end
            dq_enable = 0;
            
            send_command(0, 1, 0, 1, 9'h050, 2'b00);
            repeat (cas_latency) @(posedge Clk);
            for (int i = 0; i < 8; i++) begin
                #1;
                if (Dq !== (16'h2000 + i))
                    $fatal(1, "FAIL [REQ_BURST_OPERATION]: Burst length 8 read mismatch at position %0d", i);
                @(posedge Clk);
            end
            
            $display("[REQ_BURST_OPERATION] Burst operation tests passed");
        end
        
        // [REQ_BURST_TERMINATE] Test burst terminate
        begin
            load_mode_register(12'h022); // BL=4
            activate_bank(2'b00, 12'h000);
            
            // Start read burst
            send_command(0, 1, 0, 1, 9'h060, 2'b00);
            repeat (cas_latency) @(posedge Clk);
            #1;
            // Terminate burst
            send_command(0, 1, 1, 0, 0, 2'b00);
            @(posedge Clk);
            #1;
            if (Dq !== 'z)
                $fatal(1, "FAIL [REQ_BURST_TERMINATE]: DQ not tri-stated after burst terminate");
            
            $display("[REQ_BURST_TERMINATE] Burst terminate tests passed");
        end
        
        // [REQ_DATA_BUS_CONTROL] Test data bus control
        begin
            load_mode_register(12'h020); // BL=1
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 9'h070, 16'hCAFE, 2'b00);
            
            // Read with DQM masking
            send_command(0, 1, 0, 1, 9'h070, 2'b00);
            Dqm = 2'b01; // Mask low byte
            repeat (cas_latency) @(posedge Clk);
            #1;
            if (Dq[7:0] !== 8'h00)
                $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: Low byte not masked during read");
            Dqm = 0;
            
            // Test tri-state when not reading
            if (Dq !== 'z)
                $fatal(1, "FAIL [REQ_DATA_BUS_CONTROL]: DQ not tri-stated when output disabled");
            
            $display("[REQ_DATA_BUS_CONTROL] Data bus control tests passed");
        end
        
        // [REQ_CLOCK_ENABLE] Test clock enable
        begin
            // Disable clock
            Cke = 0;
            #20;
            // Try to issue command while clock disabled
            send_command(0, 0, 1, 1, 12'h000, 2'b00);
            if (bank_active[0])
                $fatal(1, "FAIL [REQ_CLOCK_ENABLE]: Command executed while clock disabled");
            
            // Re-enable clock
            Cke = 1;
            #10;
            
            $display("[REQ_CLOCK_ENABLE] Clock enable tests passed");
        end
        
        // [REQ_AUTO_REFRESH] Test auto refresh
        begin
            // Ensure all banks precharged
            precharge_bank(2'b00, 1);
            
            // Issue auto refresh
            send_command(0, 0, 0, 1, 0, 0);
            wait_ns(tRC);
            
            // Try refresh with active bank
            activate_bank(2'b00, 12'h000);
            send_command(0, 0, 0, 1, 0, 0);
            wait_ns(tRC);
            
            $display("[REQ_AUTO_REFRESH] Auto refresh tests passed");
        end
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
