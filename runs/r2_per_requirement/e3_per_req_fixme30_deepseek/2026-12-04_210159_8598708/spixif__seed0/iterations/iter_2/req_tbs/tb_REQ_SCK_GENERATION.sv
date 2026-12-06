`timescale 1ns/1ps

module tb_REQ_SCK_GENERATION;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer test_count = 0;
    
    // Clock generation
    localparam CLK_PERIOD = 10;
    always #(CLK_PERIOD/2) Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to reset DUT with proper settling time
    task reset_dut;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'h000;
            MISO = 0;
            // Hold reset for multiple cycles
            repeat (5) @(negedge Clk);
            Rst = 0;
            // Wait for reset state to fully propagate
            repeat (10) @(negedge Clk);
        end
    endtask
    
    // Task to wait for a specific number of clock cycles
    task wait_cycles(input integer cycles);
        integer i;
        begin
            for (i = 0; i < cycles; i = i + 1) begin
                @(negedge Clk);
            end
        end
    endtask
    
    // Task to configure DUT and wait for settling
    task configure_dut(input [1:0] mode, input [2:0] rate, input lsb);
        begin
            Mode = mode;
            Rate = rate;
            LSB = lsb;
            // Wait for configuration to take effect with sufficient settling time
            repeat (10) @(negedge Clk);
        end
    endtask
    
    // Task to check SCK idle level
    task check_sck_idle(input [1:0] mode, input [2:0] rate, input [7:0] expected_idle);
        begin
            reset_dut();
            configure_dut(mode, rate, 0);
            // Sample on posedge to ensure stable output
            @(posedge Clk);
            #1; // Small delay to avoid sampling during transition
            if (SCK !== expected_idle) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK idle level mismatch for Mode=%0d Rate=%0d. Expected=%0b Got=%0b", 
                       mode, rate, expected_idle, SCK);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check SCK toggling
    task check_sck_toggle(input [1:0] mode, input [2:0] rate);
        reg [7:0] sck_prev;
        integer toggle_count;
        integer i;
        begin
            reset_dut();
            configure_dut(mode, rate, 0);
            DAV = 1;
            TD = 9'h0AA; // Test data
            repeat (2) @(negedge Clk);
            DAV = 0;
            
            // Wait for SS to go low (start of transmission)
            wait_cycles(10);
            if (SS !== 0) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] SS did not go low for Mode=%0d Rate=%0d", mode, rate);
            end
            
            // Sample SCK toggling on posedge edges
            toggle_count = 0;
            sck_prev = SCK;
            for (i = 0; i < 50; i = i + 1) begin
                @(posedge Clk);
                #1;
                if (SCK !== sck_prev) begin
                    toggle_count = toggle_count + 1;
                    sck_prev = SCK;
                end
            end
            
            if (toggle_count < 8) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] SCK did not toggle enough times for Mode=%0d Rate=%0d. Toggles=%0d", 
                       mode, rate, toggle_count);
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check OSR clock enable (CE_OSR) indirectly through data shifting
    task check_osr_clock(input [1:0] mode, input [2:0] rate, input lsb_first);
        reg [8:0] test_data;
        reg [8:0] expected_mosi;
        integer i;
        reg [7:0] mosi_samples;
        begin
            reset_dut();
            configure_dut(mode, rate, lsb_first);
            test_data = 9'b101010101;
            TD = test_data;
            DAV = 1;
            repeat (2) @(negedge Clk);
            DAV = 0;
            
            // Wait for transmission to start
            wait_cycles(10);
            if (SS !== 0) begin
                $fatal(1, "FAIL: [REQ_SCK_GENERATION] SS did not go low for OSR check Mode=%0d Rate=%0d", mode, rate);
            end
            
            // Sample MOSI during transmission on posedge edges
            mosi_samples = 0;
            for (i = 0; i < 8; i = i + 1) begin
                @(posedge Clk);
                #1;
                mosi_samples[i] = MOSI;
            end
            
            // Check MOSI data
            if (lsb_first) begin
                expected_mosi = test_data;
                for (i = 0; i < 8; i = i + 1) begin
                    if (mosi_samples[i] !== expected_mosi[i]) begin
                        $fatal(1, "FAIL: [REQ_SCK_GENERATION] MOSI bit %0d mismatch for LSB-first Mode=%0d Rate=%0d. Expected=%0b Got=%0b",
                               i, mode, rate, expected_mosi[i], mosi_samples[i]);
                    end
                end
            end else begin
                expected_mosi = test_data;
                for (i = 0; i < 8; i = i + 1) begin
                    if (mosi_samples[i] !== expected_mosi[7-i]) begin
                        $fatal(1, "FAIL: [REQ_SCK_GENERATION] MOSI bit %0d mismatch for MSB-first Mode=%0d Rate=%0d. Expected=%0b Got=%0b",
                               i, mode, rate, expected_mosi[7-i], mosi_samples[i]);
                    end
                end
            end
            test_count = test_count + 1;
        end
    endtask
    
    // Task to check SCK inverted idle level
    task check_sck_inverted_idle(input [1:0] mode, input [2:0] rate);
        reg [7:0] expected_idle;
        begin
            // For modes 2 and 3, SCK idle is high (CPOL=1)
            if (mode[1]) begin
                expected_idle = 1;
            end else begin
                expected_idle = 0;
            end
            check_sck_idle(mode, rate, expected_idle);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Clk = 0;
        Rst = 0;
        DAV = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        TD = 9'h000;
        MISO = 0;
        
        // Test 1: SCK idle level for all modes
        $display("Testing SCK idle levels...");
        // Mode 0: CPOL=0, CPHA=0 -> idle low
        check_sck_idle(2'b00, 3'b000, 0);
        // Mode 1: CPOL=0, CPHA=1 -> idle low
        check_sck_idle(2'b01, 3'b000, 0);
        // Mode 2: CPOL=1, CPHA=0 -> idle high
        check_sck_idle(2'b10, 3'b000, 1);
        // Mode 3: CPOL=1, CPHA=1 -> idle high
        check_sck_idle(2'b11, 3'b000, 1);
        
        // Test 2: SCK inverted idle level
        $display("Testing SCK inverted idle levels...");
        check_sck_inverted_idle(2'b00, 3'b000);
        check_sck_inverted_idle(2'b01, 3'b000);
        check_sck_inverted_idle(2'b10, 3'b000);
        check_sck_inverted_idle(2'b11, 3'b000);
        
        // Test 3: SCK toggle events for different rates
        $display("Testing SCK toggle events...");
        check_sck_toggle(2'b00, 3'b000);
        check_sck_toggle(2'b00, 3'b001);
        check_sck_toggle(2'b00, 3'b010);
        check_sck_toggle(2'b00, 3'b011);
        check_sck_toggle(2'b00, 3'b100);
        check_sck_toggle(2'b00, 3'b101);
        check_sck_toggle(2'b00, 3'b110);
        check_sck_toggle(2'b00, 3'b111);
        
        // Test 4: OSR clock active (data shifting) for different modes and LSB settings
        $display("Testing OSR clock active...");
        // Test all mode combinations with MSB-first
        check_osr_clock(2'b00, 3'b000, 0);
        check_osr_clock(2'b01, 3'b000, 0);
        check_osr_clock(2'b10, 3'b000, 0);
        check_osr_clock(2'b11, 3'b000, 0);
        
        // Test all mode combinations with LSB-first
        check_osr_clock(2'b00, 3'b000, 1);
        check_osr_clock(2'b01, 3'b000, 1);
        check_osr_clock(2'b10, 3'b000, 1);
        check_osr_clock(2'b11, 3'b000, 1);
        
        // Test with different rates
        check_osr_clock(2'b00, 3'b001, 0);
        check_osr_clock(2'b00, 3'b010, 0);
        check_osr_clock(2'b00, 3'b100, 0);
        
        $display("PASS: [REQ_SCK_GENERATION]");
        $finish;
    end
    
endmodule
