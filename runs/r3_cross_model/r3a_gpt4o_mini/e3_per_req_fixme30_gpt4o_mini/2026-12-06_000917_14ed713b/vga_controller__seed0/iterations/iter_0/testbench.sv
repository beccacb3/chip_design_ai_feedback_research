`timescale 1ns/1ps

// ===== Requirement Group: REQ_CLK_DIV_RESET =====
module tb_REQ_CLK_DIV_RESET;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period in ns
    localparam RESET_TIME = 10; // Reset time in ns

    // DUT signals
    reg reset_n;
    reg clk_50;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(3'b000), // Not used in this test
        .read_data(3'b000), // Not used in this test
        .SW(9'b000000000), // Not used in this test
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50; // Toggle clock every half period
    end

    // Reset and check clk_25 behavior
    initial begin
        // Initialize reset
        reset_n = 0;
        #(RESET_TIME); // Hold reset for a short duration
        reset_n = 1; // Release reset

        // Wait for a few clock cycles to observe clk_25 behavior
        wait(clk_50); // Wait for the first rising edge of clk_50
        check_clk_div();
        
        // Finish simulation
        $display("PASS: [REQ_CLK_DIV_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check clk_25 behavior
    task check_clk_div;
        reg clk_25;
        integer count;

        // Initialize clk_25
        clk_25 = 0;
        count = 0;

        // Monitor clk_50 and toggle clk_25 accordingly
        forever begin
            @(posedge clk_50);
            count = count + 1;

            // Toggle clk_25 every two clk_50 cycles
            if (count % 2 == 0) begin
                clk_25 = ~clk_25;
            end

            // Check if clk_25 is cleared on reset
            if (!reset_n) begin
                if (clk_25 !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clk_25 should be 0 during reset"); end
                end
            end else begin
                // Check if clk_25 toggles correctly after reset
                if (count > 2 && clk_25 !== (count % 2)) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_CLK_DIV_RESET] clk_25 did not toggle correctly after reset"); end
                end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_HORIZONTAL_COUNTER_RESET =====
module tb_REQ_HORIZONTAL_COUNTER_RESET;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Reset and check behavior
    initial begin
        // Initialize signals
        reset_n = 1;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        @(posedge clk_50);
        reset_n = 0; // Assert reset
        @(posedge clk_50);
        reset_n = 1; // Deassert reset

        // Wait for a few clock cycles to allow DUT to stabilize
        repeat (5) @(posedge clk_50);

        // Check horizontal counter (hc) reset
        if (dut.hc !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] Horizontal counter (hc) not reset to 0"); end

        // Check VGA_HS signal
        if (dut.VGA_HS !== 1) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] VGA_HS not deasserted (expected 1)"); end

        // Check vsenable signal
        if (dut.vsenable !== 0) 
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_COUNTER_RESET] vsenable not cleared to 0"); end

        // If all checks pass
        $display("PASS: [REQ_HORIZONTAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_HORIZONTAL_SYNC_TIMING =====
module tb_REQ_HORIZONTAL_SYNC_TIMING;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE = 96;
    localparam H_BACK_PORCH = 48;
    localparam H_TOTAL = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH; // 800

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #(CLK_PERIOD);
        reset_n = 1; // Release reset
        #(CLK_PERIOD);

        // Check horizontal sync timing
        check_horizontal_sync_timing();

        // End simulation
        $display("PASS: [REQ_HORIZONTAL_SYNC_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check horizontal sync timing
    task check_horizontal_sync_timing;
        integer hc;
        integer last_hc;

        // Loop through horizontal counts
        for (hc = 0; hc < H_TOTAL; hc++) begin
            // Wait for the next clock cycle
            @(posedge clk_50);

            // Check VGA_HS signal
            if (hc < H_VISIBLE || (hc >= (H_VISIBLE + H_FRONT_PORCH) && hc < (H_VISIBLE + H_FRONT_PORCH + H_BACK_PORCH))) begin
                if (VGA_HS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during visible region and front porch"); end
                end
            end else if (hc >= (H_VISIBLE + H_FRONT_PORCH) && hc < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE)) begin
                if (VGA_HS !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low during sync pulse"); end
                end
            end else if (hc >= (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE) && hc < H_TOTAL) begin
                if (VGA_HS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during back porch"); end
                end
            end

            // Check line end condition
            if (hc == H_TOTAL - 1) begin
                if (VGA_HS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high at the end of the last horizontal line"); end
                end
            end

            // Check last back porch count
            if (hc == H_TOTAL - 1) begin
                last_hc = hc;
                @(posedge clk_50);
                if (last_hc == H_TOTAL - 1 && VGA_HS !== 1'b1) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_HORIZONTAL_SYNC_TIMING] Last back porch count should keep VGA_HS high"); end
                end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_VERTICAL_COUNTER_RESET =====
module tb_REQ_VERTICAL_COUNTER_RESET;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 1;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        @(posedge clk_50);
        reset_n = 0; // Assert reset
        @(posedge clk_50);
        reset_n = 1; // Deassert reset

        // Wait for a few clock cycles to allow DUT to stabilize
        repeat (5) @(posedge clk_50);

        // Check vertical counter reset behavior
        if (VGA_VS !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] VGA_VS should be 1 after reset"); end
        end

        // Check if vertical counter (vc) is reset to 0
        // Assuming vc is indirectly observable through VGA_VS and read_addr
        if (read_addr !== 11'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] read_addr should be 0 after reset"); end
        end

        // Check if LEDR reflects the reset state
        if (LEDR !== 10'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_COUNTER_RESET] LEDR should be 0 after reset"); end
        end

        // If all checks pass
        $display("PASS: [REQ_VERTICAL_COUNTER_RESET]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_VERTICAL_SYNC_TIMING =====
module tb_REQ_VERTICAL_SYNC_TIMING;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam VISIBLE_HEIGHT = 480;
    localparam FRONT_PORCH_START = 480;
    localparam FRONT_PORCH_END = 491;
    localparam SYNC_PULSE_START = 491;
    localparam SYNC_PULSE_END = 493;
    localparam BACK_PORCH_START = 493;
    localparam BACK_PORCH_END = 524;
    localparam FRAME_END = 523;

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #CLK_PERIOD;
        reset_n = 1; // Release reset

        // Wait for a few clock cycles to allow the DUT to stabilize
        #(CLK_PERIOD * 10);

        // Check vertical sync timing
        check_vertical_sync_timing();

        // End simulation
        $display("PASS: [REQ_VERTICAL_SYNC_TIMING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to check vertical sync timing
    task check_vertical_sync_timing;
        integer vc;
        begin
            for (vc = 0; vc <= FRAME_END; vc++) begin
                // Simulate the vertical counter behavior
                @(posedge clk_50);
                if (vc < VISIBLE_HEIGHT) begin
                    if (!VGA_VS) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during visible region (vc = %0d)", vc); end
                    end
                end else if (vc >= FRONT_PORCH_START && vc < FRONT_PORCH_END) begin
                    if (!VGA_VS) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during front porch (vc = %0d)", vc); end
                    end
                end else if (vc >= SYNC_PULSE_START && vc < SYNC_PULSE_END) begin
                    if (VGA_VS) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse (vc = %0d)", vc); end
                    end
                end else if (vc >= BACK_PORCH_START && vc < BACK_PORCH_END) begin
                    if (!VGA_VS) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during back porch (vc = %0d)", vc); end
                    end
                end else if (vc == FRAME_END) begin
                    if (VGA_VS) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low at frame end (vc = %0d)", vc); end
                    end
                end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PIXEL_OUTPUT_BLANKING =====
module tb_REQ_PIXEL_OUTPUT_BLANKING;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_SYNC_PULSE = 96; // Horizontal sync pulse width
    localparam H_BACK_PORCH = 48; // Horizontal back porch
    localparam H_VISIBLE = 640; // Horizontal visible area
    localparam H_FRONT_PORCH = 16; // Horizontal front porch
    localparam H_TOTAL = H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE + H_FRONT_PORCH; // Total horizontal period

    localparam V_SYNC_PULSE = 2; // Vertical sync pulse width
    localparam V_BACK_PORCH = 33; // Vertical back porch
    localparam V_VISIBLE = 480; // Vertical visible area
    localparam V_FRONT_PORCH = 10; // Vertical front porch
    localparam V_TOTAL = V_SYNC_PULSE + V_BACK_PORCH + V_VISIBLE + V_FRONT_PORCH; // Total vertical period

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1;

        // Wait for a few clock cycles to allow the DUT to stabilize
        #(CLK_PERIOD * 10);

        // Test blanking period
        test_blanking_period();

        // Test visible outside pattern
        test_visible_outside_pattern();

        // If all tests pass
        $display("PASS: [REQ_PIXEL_OUTPUT_BLANKING]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test blanking period
    task test_blanking_period;
        integer h, v;

        // Simulate horizontal and vertical blanking
        for (v = 0; v < V_TOTAL; v++) begin
            for (h = 0; h < H_TOTAL; h++) begin
                // Check if we are in the blanking period
                if (h < H_SYNC_PULSE || (h >= (H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE))) begin
                    // During blanking, RGB should be 0
                    if (VGA_R !== 4'b0000 || VGA_G !== 4'b0000 || VGA_B !== 4'b0000) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB output not zero during blanking period"); end
                    end
                end
                // Wait for the next clock cycle
                #(CLK_PERIOD);
            end
        end
    endtask

    // Task to test visible outside pattern
    task test_visible_outside_pattern;
        integer h, v;

        // Simulate visible area
        for (v = 0; v < V_TOTAL; v++) begin
            for (h = 0; h < H_TOTAL; h++) begin
                // Check if we are in the visible area
                if (h >= H_SYNC_PULSE && h < (H_SYNC_PULSE + H_BACK_PORCH + H_VISIBLE)) begin
                    // During visible area, RGB should not be zero
                    if (VGA_R === 4'b0000 && VGA_G === 4'b0000 && VGA_B === 4'b0000) begin
                        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_BLANKING] RGB output is zero during visible area"); end
                    end
                end
                // Wait for the next clock cycle
                #(CLK_PERIOD);
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_PIXEL_OUTPUT_VISIBLE =====
module tb_REQ_PIXEL_OUTPUT_VISIBLE;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;  // Horizontal visible area
    localparam V_VISIBLE = 480;   // Vertical visible area

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Reset and stimulus generation
    initial begin
        reset_n = 0;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1;
        #(CLK_PERIOD * 10); // Wait for some time after reset

        // Test pattern area
        test_pattern_area();
        
        // End simulation
        $display("PASS: [REQ_PIXEL_OUTPUT_VISIBLE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to generate test pattern area
    task test_pattern_area;
        integer hc, vc;
        reg [2:0] expected_color;

        // Loop through visible area
        for (vc = 0; vc < V_VISIBLE; vc++) begin
            for (hc = 0; hc < H_VISIBLE; hc++) begin
                // Simulate the pixel data based on position
                expected_color = (hc[2:0] ^ vc[2:0]); // Example pattern
                
                // Drive the pixel input
                pixel = expected_color;
                read_data = expected_color; // Simulate reading the same color
                
                // Wait for the next clock cycle
                #(CLK_PERIOD);
                
                // Check if the output is as expected
                if (VGA_R !== expected_color[2:0] || VGA_G !== expected_color[2:0] || VGA_B !== expected_color[2:0]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs do not match expected values at hc=%0d, vc=%0d", hc, vc); end
                end
            end
        end
    endtask

endmodule

// ===== Requirement Group: REQ_READ_ADDR_GENERATION =====
module tb_REQ_READ_ADDR_GENERATION;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam MAX_HC = 400;     // Maximum horizontal count for read_addr generation
    localparam MAX_VC = 480;     // Maximum vertical count for read_addr generation

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Task to reset the DUT
    task reset_dut;
        begin
            reset_n = 0;
            #(CLK_PERIOD) reset_n = 1;
            #(CLK_PERIOD); // Wait for one clock cycle after reset
        end
    endtask

    // Task to check read_addr and vid_data
    task check_read_addr(input int hc, input int vc, input int expected_read_addr);
        begin
            // Wait for the DUT to settle
            #(CLK_PERIOD);
            if (read_addr !== expected_read_addr) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_ADDR_GENERATION] Expected read_addr = %0d, got %0d", expected_read_addr, read_addr); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset_dut;
        SW = 9'b0;
        pixel = 3'b0;
        read_data = 3'b0;

        // Test case 1: read_addr_active (hc < 400 && vc < 480)
        for (int vc = 0; vc < 48; vc++) begin
            for (int hc = 0; hc < 400; hc++) begin
                // Calculate expected read_addr
                int expected_read_addr = (hc / 10) + ((vc / 10) * 48);
                check_read_addr(hc, vc, expected_read_addr);
            end
        end

        // Test case 2: read_addr_inactive (hc >= 400 || vc >= 480)
        for (int vc = 0; vc < 50; vc++) begin
            for (int hc = 400; hc < 800; hc++) begin
                check_read_addr(hc, vc, 0);
            end
        end

        for (int vc = 480; vc < 600; vc++) begin
            for (int hc = 0; hc < 400; hc++) begin
                check_read_addr(hc, vc, 0);
            end
        end

        // If all checks pass
        $display("PASS: [REQ_READ_ADDR_GENERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_LED_STATUS_OUTPUT =====
module tb_REQ_LED_STATUS_OUTPUT;
    reg __req_done = 1'b0;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Task to check LEDR output
    task check_led_output;
        input [8:0] expected_SW;
        input expected_reset_n;
        begin
            // Check LEDR[8:0] mirrors SW[8:0]
            if (LEDR[8:0] !== expected_SW) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR does not match SW"); end
            end
            
            // Check LEDR[9] reflects reset_n
            if (LEDR[9] !== expected_reset_n) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_LED_STATUS_OUTPUT] LEDR[9] does not match reset_n"); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 9'b000000000;
        pixel = 3'b000;
        read_data = 3'b000;

        // Apply reset
        #CLK_PERIOD;
        reset_n = 1; // Release reset

        // Test case 1: Check LEDR after reset
        #CLK_PERIOD;
        check_led_output(9'b000000000, 1'b0); // Expect LEDR to reflect reset state

        // Test case 2: Check LEDR with SW set
        SW = 9'b101010101; // Set some switches
        #CLK_PERIOD;
        check_led_output(SW, 1'b1); // Expect LEDR to reflect SW state

        // Test case 3: Check LEDR with reset_n low
        reset_n = 0; // Assert reset
        #CLK_PERIOD;
        check_led_output(9'b101010101, 1'b0); // Expect LEDR to reflect reset state

        // Test case 4: Release reset and check LEDR again
        reset_n = 1; // Release reset
        #CLK_PERIOD;
        check_led_output(9'b101010101, 1'b1); // Expect LEDR to reflect SW state

        // Test case 5: Check LEDR with all switches off
        SW = 9'b000000000; // Set all switches off
        #CLK_PERIOD;
        check_led_output(SW, 1'b1); // Expect LEDR to reflect SW state

        // End of tests
        $display("PASS: [REQ_LED_STATUS_OUTPUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module vga_controller_combined_tb;
    tb_REQ_CLK_DIV_RESET u_REQ_CLK_DIV_RESET();
    tb_REQ_HORIZONTAL_COUNTER_RESET u_REQ_HORIZONTAL_COUNTER_RESET();
    tb_REQ_HORIZONTAL_SYNC_TIMING u_REQ_HORIZONTAL_SYNC_TIMING();
    tb_REQ_VERTICAL_COUNTER_RESET u_REQ_VERTICAL_COUNTER_RESET();
    tb_REQ_VERTICAL_SYNC_TIMING u_REQ_VERTICAL_SYNC_TIMING();
    tb_REQ_PIXEL_OUTPUT_BLANKING u_REQ_PIXEL_OUTPUT_BLANKING();
    tb_REQ_PIXEL_OUTPUT_VISIBLE u_REQ_PIXEL_OUTPUT_VISIBLE();
    tb_REQ_READ_ADDR_GENERATION u_REQ_READ_ADDR_GENERATION();
    tb_REQ_LED_STATUS_OUTPUT u_REQ_LED_STATUS_OUTPUT();

    initial begin
        wait (u_REQ_CLK_DIV_RESET.__req_done && u_REQ_HORIZONTAL_COUNTER_RESET.__req_done && u_REQ_HORIZONTAL_SYNC_TIMING.__req_done && u_REQ_VERTICAL_COUNTER_RESET.__req_done && u_REQ_VERTICAL_SYNC_TIMING.__req_done && u_REQ_PIXEL_OUTPUT_BLANKING.__req_done && u_REQ_PIXEL_OUTPUT_VISIBLE.__req_done && u_REQ_READ_ADDR_GENERATION.__req_done && u_REQ_LED_STATUS_OUTPUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
